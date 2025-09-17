#!/usr/bin/env bash
set -euo pipefail

SRC_PROJECT="arcadia-2-450608"
DST_PROJECT=""

echo "🔑 Ensuring Artifact Registry API is enabled..."
gcloud services enable artifactregistry.googleapis.com --project "$SRC_PROJECT"
gcloud services enable artifactregistry.googleapis.com --project "$DST_PROJECT"

echo "🔍 Discovering repositories in $SRC_PROJECT ..."
REPOS=$(gcloud artifacts repositories list \
  --project "$SRC_PROJECT" \
  --format="value(name,location)")

for entry in $REPOS; do
  REPO=$(echo "$entry" | awk '{print $1}')
  REGION=$(echo "$entry" | awk '{print $2}')

  echo -e "\n📂 Repo: $REPO (region: $REGION)"

  # List all images (microservices) in repo
  IMAGES=$(gcloud artifacts docker images list \
    $REGION-docker.pkg.dev/$SRC_PROJECT/$REPO \
    --format="value(IMAGE)" || true)

  for IMAGE in $IMAGES; do
    echo "   📦 Image: $IMAGE"

    # Decide how many tags to fetch
    if [[ "$REPO" == "ruh-helm" ]]; then
      LIMIT=2
    else
      LIMIT=1
    fi

    # Get latest N tags
    TAGS=$(gcloud artifacts docker tags list "$IMAGE" \
      --sort-by=~UPDATE_TIME \
      --limit=$LIMIT \
      --format="value(TAG)" || true)

    for TAG in $TAGS; do
      SRC_IMAGE="$IMAGE:$TAG"
      DST_IMAGE=$(echo "$SRC_IMAGE" | sed "s|$SRC_PROJECT|$DST_PROJECT|")

      echo "      ➡️ Migrating $SRC_IMAGE → $DST_IMAGE"

      docker pull "$SRC_IMAGE"
      docker tag "$SRC_IMAGE" "$DST_IMAGE"
      docker push "$DST_IMAGE"
    done
  done
done

echo -e "\n✅ Migration complete!"
