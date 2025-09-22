#!/usr/bin/env bash
set -euo pipefail

# Memorystore (Redis) cross-project migration
# Source  : project arcadia-2-450608, region us-central1, instance ruh-ai-prod-redis (Redis 7.2, 2 GB, AUTH on, TLS off)
# Dest    : project radiant-moon-470512-m9, region us-central1, instance ruh-ai-prod-redis (same sizing/version by default)
# Bucket  : gs://memorystore-ruh-prod-redis (created in destination project if missing)
# Network : projects/radiant-moon-470512-m9/global/networks/default
#
# Requirements on this VM (in source project):
#   - gcloud, gsutil, jq installed
#   - The identity running this script has sufficient IAM in BOTH projects:
#       Source: roles/redis.editor, roles/storage.admin (bucket IAM changes)
#       Dest  : roles/redis.admin, roles/storage.admin, roles/compute.networkViewer
#
# This script will:
#   1) Verify/enable required APIs (if caller has permission)
#   2) Ensure the destination bucket exists and has versioning on
#   3) Grant temporary bucket IAM to the source/destination Redis service accounts
#   4) Export RDB from source instance -> GCS
#   5) Create destination instance if missing (with matching config)
#   6) Import RDB into destination (destination unavailable during import)
#   7) Revoke temporary bucket IAM (cleanup)

SRC_PROJECT="arcadia-2-450608"
SRC_REGION="${SRC_REGION:-us-central1}"
SRC_INSTANCE="${SRC_INSTANCE:-ruh-ai-prod-redis}"

DEST_PROJECT="radiant-moon-470512-m9"
DEST_REGION="${DEST_REGION:-us-central1}"
DEST_INSTANCE="${DEST_INSTANCE:-ruh-ai-prod-redis}"
DEST_NETWORK="${DEST_NETWORK:-projects/radiant-moon-470512-m9/global/networks/default}"

BUCKET_URI="${BUCKET_URI:-gs://memorystore-ruh-prod-redis}"
RDB_OBJECT="${RDB_OBJECT:-memorystore-exports/dump-$(date +%Y%m%d-%H%M%S).rdb}"

TIER="${TIER:-STANDARD_HA}"                # STANDARD_HA or BASIC
MEMORY_SIZE_GB="${MEMORY_SIZE_GB:-2}"
REDIS_VERSION="${REDIS_VERSION:-REDIS_7_2}"
AUTH_ENABLED="${AUTH_ENABLED:-true}"       # true/false
TRANSIT_ENCRYPTION="${TRANSIT_ENCRYPTION:-DISABLED}"  # DISABLED or SERVER_AUTHENTICATION
CONNECT_MODE="${CONNECT_MODE:-PRIVATE_SERVICE_ACCESS}"

CLEANUP_IAM="${CLEANUP_IAM:-true}"
QUIET="${QUIET:-false}"

log() { [[ "${QUIET}" == "true" ]] || echo -e "$@"; }
err() { echo -e "❌ $@" 1>&2; }
req() { command -v "$1" >/dev/null 2>&1 || { err "Missing required tool: $1"; exit 1; }; }

check_or_enable_api() {
  local project="$1" api="$2"
  if ! gcloud services list --project "$project" --enabled --format="value(config.name)" | grep -q "^${api}$"; then
    log "🔧 Enabling API ${api} in ${project} (if permitted)..."
    gcloud services enable "${api}" --project "${project}" || log "⚠️  Could not enable ${api} in ${project}; ensure it is enabled."
  fi
}

ensure_bucket() {
  local bucket_uri="$1"
  local bucket="$(echo "$bucket_uri" | sed -E 's#^gs://##')"
  if gsutil ls -b "gs://${bucket}" >/dev/null 2>&1; then
    log "✅ Bucket exists: gs://${bucket}"
  else
    log "🪣 Creating bucket gs://${bucket} in ${DEST_REGION} (project: ${DEST_PROJECT})"
    gsutil mb -p "${DEST_PROJECT}" -l "${DEST_REGION}" -b on "gs://${bucket}"
  fi
  gsutil versioning set on "gs://${bucket}" >/dev/null 2>&1 || true
}

get_source_export_sa() {
  gcloud redis instances describe "${SRC_INSTANCE}" \
    --project "${SRC_PROJECT}" --region "${SRC_REGION}" \
    --format='value(persistenceIamIdentity)'
}

get_dest_import_sa_email() {
  local dest_proj_num
  dest_proj_num="$(gcloud projects describe "${DEST_PROJECT}" --format='value(projectNumber)')"
  echo "service-${dest_proj_num}@cloud-redis.iam.gserviceaccount.com"
}

grant_bucket_role() {
  local member="$1" role="$2" bucket_uri="$3"
  log "🔐 Granting ${role} on ${bucket_uri} to ${member}"
  gsutil iam ch "serviceAccount:${member}:${role}" "${bucket_uri}"
}

revoke_bucket_role() {
  local member="$1" role="$2" bucket_uri="$3"
  log "🧹 Revoking ${role} on ${bucket_uri} from ${member}"
  gsutil iam ch -d "serviceAccount:${member}:${role}" "${bucket_uri}" || true
}

export_to_gcs() {
  local dest="${BUCKET_URI%/}/${RDB_OBJECT}"
  log "📤 Exporting source Redis to ${dest} ..."
  gcloud redis instances export "${dest}" "${SRC_INSTANCE}" \
    --project "${SRC_PROJECT}" --region "${SRC_REGION}"
}

ensure_psa() {
  local project="${DEST_PROJECT}"
  # Derive network name even if DEST_NETWORK is a full resource path
  local net_name
  net_name="$(basename "${DEST_NETWORK}")"

  log "🔎 Checking Private Service Access (PSA) on network: ${net_name} in project: ${project}"

  # Ensure API is enabled
  gcloud services enable servicenetworking.googleapis.com --project "${project}" >/dev/null 2>&1 || true

  # If already connected, bail out early
  if gcloud services vpc-peerings list \
        --project "${project}" \
        --network "${net_name}" \
        --format="value(peering, state)" 2>/dev/null | grep -q .; then
    log "✅ Private Service Access appears configured on ${net_name} (peering exists)."
    return 0
  fi

  # Allocate a /24 for PSA that won't overlap your existing ranges
  local range_name="psa-default"
  local cidr_block="192.168.240.0/24"

  if ! gcloud compute addresses describe "${range_name}" \
        --project "${project}" --global >/dev/null 2>&1; then
    log "🧩 Allocating PSA range ${cidr_block} as ${range_name}"
    gcloud compute addresses create "${range_name}" \
      --project "${project}" \
      --global \
      --purpose=VPC_PEERING \
      --addresses="${cidr_block%%/*}" \
      --prefix-length="${cidr_block#*/}" \
      --network="${net_name}"
  else
    log "ℹ️  Global address range ${range_name} already exists; reusing it."
  fi

  log "🔗 Connecting VPC peering to Service Networking (servicenetworking.googleapis.com)"
  gcloud services vpc-peerings connect \
    --project="${project}" \
    --service=servicenetworking.googleapis.com \
    --network="${net_name}" \
    --ranges="${range_name}"

  # Wait for peering to become active (simple poll)
  log "⏳ Waiting for PSA peering to become ACTIVE..."
  for i in {1..20}; do
    state="$(gcloud services vpc-peerings list \
               --project "${project}" \
               --network "${net_name}" \
               --format="value(state)" 2>/dev/null)"
    if [[ "${state}" == "ACTIVE" ]]; then
      log "✅ PSA peering is ACTIVE."
      return 0
    fi
    sleep 5
  done

  log "⚠️  PSA peering did not report ACTIVE yet; proceeding (it may still finish shortly)."
}


create_dest_instance_if_missing() {
  if gcloud redis instances describe "${DEST_INSTANCE}" --project "${DEST_PROJECT}" --region "${DEST_REGION}" >/dev/null 2>&1; then
    log "✅ Destination instance already exists: ${DEST_INSTANCE}"
    return 0
  fi

  local auth_flag=""
  if [[ "${AUTH_ENABLED}" == "true" ]]; then
    auth_flag="--auth-enabled"
  fi

  log "🧱 Creating destination instance: ${DEST_INSTANCE} (${TIER}, ${MEMORY_SIZE_GB}GB, ${REDIS_VERSION})"
  
  case "${TIER^^}" in
    STANDARD_HA) TIER_NORM="standard" ;;
    STANDARD)    TIER_NORM="standard" ;;   # in case you pass STANDARD
    BASIC)       TIER_NORM="basic" ;;
    *) echo "❌ Unknown TIER: ${TIER}. Use BASIC or STANDARD_HA"; exit 1 ;;
  esac

  # Redis version: accept REDIS_7_2, redis_7_2, or similar → redis_7_2
  REDIS_VERSION_NORM="${REDIS_VERSION,,}"               # to lowercase
  # Optional: allow plain "7_2" or "7.2"
  if [[ ! "${REDIS_VERSION_NORM}" =~ ^redis_ ]]; then
    REDIS_VERSION_NORM="redis_${REDIS_VERSION_NORM//./_}"
  fi

  # Connect mode: PRIVATE_SERVICE_ACCESS / DIRECT_PEERING → private-service-access / direct-peering
  CONNECT_MODE_NORM="${CONNECT_MODE,,}"
  CONNECT_MODE_NORM="${CONNECT_MODE_NORM//_/-}"

  # Transit encryption: DISABLED / SERVER_AUTHENTICATION → disabled / server-authentication
  TRANSIT_ENCRYPTION_NORM="${TRANSIT_ENCRYPTION,,}"
  TRANSIT_ENCRYPTION_NORM="${TRANSIT_ENCRYPTION_NORM//_/-}"

    # Detect size flag name: --memory-size (newer) vs --size (older)
  if gcloud redis instances create --help 2>/dev/null | grep -q -- '--memory-size'; then
    SIZE_FLAG="--memory-size"
  else
    SIZE_FLAG="--size"
  fi

  # Conditionally include --auth-enabled only if supported by this gcloud
  AUTH_ARGS=()
  if gcloud redis instances create --help 2>/dev/null | grep -q -- '--auth-enabled'; then
    if [[ "${AUTH_ENABLED}" == "true" ]]; then
      AUTH_ARGS+=(--auth-enabled)
    fi
  else
    log "ℹ️  This gcloud version doesn't support --auth-enabled on create; proceeding without it."
  fi

  log "🧱 Creating destination instance: ${DEST_INSTANCE} (${TIER_NORM}, ${MEMORY_SIZE_GB}GB, ${REDIS_VERSION_NORM})"
  
  gcloud redis instances create "${DEST_INSTANCE}" \
    --project "${DEST_PROJECT}" \
    --region "${DEST_REGION}" \
    --network "${DEST_NETWORK}" \
    --tier "${TIER_NORM}" \
    ${SIZE_FLAG} "${MEMORY_SIZE_GB}" \
    --redis-version "${REDIS_VERSION_NORM}" \
    --connect-mode "${CONNECT_MODE_NORM}" \
    --transit-encryption-mode "${TRANSIT_ENCRYPTION_NORM}" \
    "${AUTH_ARGS[@]}"
}

import_from_gcs() {
  local src="${BUCKET_URI%/}/${RDB_OBJECT}"
  log "📥 Importing RDB into destination (${DEST_INSTANCE}) from ${src} ..."
  gcloud redis instances import "${src}" "${DEST_INSTANCE}" \
    --project "${DEST_PROJECT}" --region "${DEST_REGION}"
}

main() {
  req gcloud; req gsutil; req jq

  log "🚀 Starting Memorystore migration"
  log "   Source: ${SRC_PROJECT}/${SRC_REGION}/${SRC_INSTANCE}"
  log "   Dest  : ${DEST_PROJECT}/${DEST_REGION}/${DEST_INSTANCE}"
  log "   Bucket: ${BUCKET_URI}"
  log "   Net   : ${DEST_NETWORK}"

  # APIs
  check_or_enable_api "${SRC_PROJECT}"  "redis.googleapis.com"
  check_or_enable_api "${SRC_PROJECT}"  "storage.googleapis.com"
  check_or_enable_api "${DEST_PROJECT}" "redis.googleapis.com"
  check_or_enable_api "${DEST_PROJECT}" "storage.googleapis.com"

  # Bucket
  ensure_bucket "${BUCKET_URI}"

  # Service accounts
  SRC_SA="$(get_source_export_sa || true)"
  if [[ -z "${SRC_SA}" ]]; then
    src_proj_num="$(gcloud projects describe "${SRC_PROJECT}" --format='value(projectNumber)')"
    SRC_SA="service-${src_proj_num}@cloud-redis.iam.gserviceaccount.com"
  fi
  DEST_SA="$(get_dest_import_sa_email)"

  SRC_SA="${SRC_SA#serviceAccount:}"
  DEST_SA="${DEST_SA#serviceAccount:}"

  log "👤 Source export SA: ${SRC_SA}"
  log "👤 Dest import SA : ${DEST_SA}"

  # Grant temporary access
  grant_bucket_role "${SRC_SA}"  "roles/storage.objectAdmin"  "${BUCKET_URI}"
  grant_bucket_role "${SRC_SA}"  "roles/storage.legacyBucketReader" "${BUCKET_URI}"
  grant_bucket_role "${DEST_SA}" "roles/storage.objectViewer" "${BUCKET_URI}"
  grant_bucket_role "${DEST_SA}" "roles/storage.legacyBucketReader" "${BUCKET_URI}"

  # Export -> Create dest if needed -> Import
  export_to_gcs
  ensure_psa
  create_dest_instance_if_missing
  import_from_gcs

  log "✅ Import completed. Destination instance is unavailable only during the import operation."

  if [[ "${CLEANUP_IAM}" == "true" ]]; then
    revoke_bucket_role "${SRC_SA}"  "roles/storage.objectAdmin"  "${BUCKET_URI}"
    revoke_bucket_role "${SRC_SA}"  "roles/storage.legacyBucketReader" "${BUCKET_URI}"
    revoke_bucket_role "${DEST_SA}" "roles/storage.objectViewer" "${BUCKET_URI}"
    revoke_bucket_role "${DEST_SA}" "roles/storage.legacyBucketReader" "${BUCKET_URI}"
  fi

  log "🎉 Done! Update your application configs to use the new endpoint in ${DEST_PROJECT}/${DEST_REGION}."
}

main "$@"

