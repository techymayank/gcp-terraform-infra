#!/bin/bash

# GitHub Workflow Analysis and Environment Setup Script
# This script clones a repo, analyzes workflows, and sets up GitHub environment variables

set -e  # Exit on any error

# GitHub Organization Configuration
GITHUB_ORG="ruh-ai"  # Change this to your GitHub organization

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Function to print colored output
print_info() {
    echo -e "${BLUE}[INFO]${NC} $1"
}

print_success() {
    echo -e "${GREEN}[SUCCESS]${NC} $1"
}

print_warning() {
    echo -e "${YELLOW}[WARNING]${NC} $1"
}

print_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

# Function to check if required tools are installed
check_dependencies() {
    print_info "Checking dependencies..."
    
    local deps=("git" "gh" "yq" "jq")
    local missing_deps=()
    
    for dep in "${deps[@]}"; do
        if ! command -v "$dep" &> /dev/null; then
            missing_deps+=("$dep")
        fi
    done
    
    if [ ${#missing_deps[@]} -ne 0 ]; then
        print_error "Missing dependencies: ${missing_deps[*]}"
        print_info "Please install the missing dependencies:"
        print_info "- git: Version control system"
        print_info "- gh: GitHub CLI tool"
        print_info "- yq: YAML processor"
        print_info "- jq: JSON processor"
        exit 1
    fi
    
    print_success "All dependencies are installed"
}

# Function to validate GitHub authentication
check_github_auth() {
    print_info "Checking GitHub authentication..."
    
    if ! gh auth status &> /dev/null; then
        print_error "GitHub CLI is not authenticated"
        print_info "Please run: gh auth login"
        exit 1
    fi
    
    # Get the current authenticated account
    local current_account=$(gh auth status 2>&1 | grep "Logged in to github.com as" | awk '{print $NF}' | tr -d '()')
    
    if [ -n "$current_account" ]; then
        print_success "GitHub CLI is authenticated as: $current_account"
        
        # Set git config to use this account by default
        git config --global credential.helper "!gh auth git-credential"
        
        # Set environment variables to prevent prompts
        export GIT_TERMINAL_PROMPT=0
        export GIT_ASKPASS=/bin/echo
    else
        print_success "GitHub CLI is authenticated"
    fi
}

# Function to clone repository
clone_repository() {
    local repo_url="$1"
    local repo_name="$2"
    local clone_dir="tmp/$repo_name"
    
    print_info "Cloning repository: $repo_name"
    
    # Create tmp directory if it doesn't exist
    mkdir -p tmp
    
    # Remove existing clone directory if it exists
    if [ -d "$clone_dir" ]; then
        rm -rf "$clone_dir"
    fi
    
    # Use gh repo clone directly to avoid account selection prompts
    # This will use the currently authenticated GitHub CLI account
    if gh repo clone "$GITHUB_ORG/$repo_name" "$clone_dir" -- --quiet 2>/dev/null; then
        print_success "Repository cloned successfully"
        return 0
    else
        # Fallback: try with GIT_ASKPASS set to avoid prompts
        print_info "Trying alternative clone method..."
        export GIT_ASKPASS=/bin/echo
        export GIT_TERMINAL_PROMPT=0
        if git clone "$repo_url" "$clone_dir" 2>/dev/null; then
            print_success "Repository cloned successfully"
            unset GIT_ASKPASS
            unset GIT_TERMINAL_PROMPT
            return 0
        else
            unset GIT_ASKPASS
            unset GIT_TERMINAL_PROMPT
            print_error "Failed to clone repository"
            return 1
        fi
    fi
}

# Function to detect workflow type (CloudRun or GKE)
detect_workflow_type() {
    local workflow_file="$1"
    
    # Check if file exists
    if [ ! -f "$workflow_file" ]; then
        echo "unknown"
        return
    fi
    
    # Check for CloudRun deployment - look for cloudrun: true OR reusable-deploy-cloudrun workflow
    if grep -q "cloudrun:.*true" "$workflow_file" 2>/dev/null || \
       grep -q "cloudrun: true" "$workflow_file" 2>/dev/null || \
       grep -q "reusable-deploy-cloudrun" "$workflow_file" 2>/dev/null; then
        echo "cloudrun"
    # Check for GKE deployment
    elif grep -q "reusable-deploy-gke" "$workflow_file" 2>/dev/null; then
        echo "gke"
    else
        echo "unknown"
    fi
}

# Function to extract variables from CloudRun workflow
extract_cloudrun_vars() {
    local workflow_file="$1"
    local temp_vars_file="/tmp/temp_cloudrun_vars_$$.txt"
    
    print_info "Extracting CloudRun variables from: $workflow_file" >&2
    
    # Extract variables using yq (all in capital letters for CloudRun)
    {
        yq eval '.jobs.build.with.gcp_artifact_registry_host // ""' "$workflow_file" | sed 's/^/GCP_ARTIFACT_REGISTRY_HOST=/'
        yq eval '.jobs.build.with.gcp_repository // ""' "$workflow_file" | sed 's/^/GCP_REPOSITORY=/'
        yq eval '.jobs.build.with.slack_channel // ""' "$workflow_file" | sed 's/^/SLACK_CHANNEL=/'
        yq eval '.jobs.deploy.with.deploy_name // ""' "$workflow_file" | sed 's/^/DEPLOY_NAME=/'
        yq eval '.jobs.deploy.with.region // ""' "$workflow_file" | sed 's/^/REGION=/'
        yq eval '.jobs.deploy.with.port // ""' "$workflow_file" | sed 's/^/PORT=/'
        yq eval '.jobs.deploy.with.memory // ""' "$workflow_file" | sed 's/^/MEMORY=/'
        yq eval '.jobs.deploy.with.cpu // ""' "$workflow_file" | sed 's/^/CPU=/'
        yq eval '.jobs.deploy.with.min_instances // ""' "$workflow_file" | sed 's/^/MIN_INSTANCES=/'
    } > "$temp_vars_file"
    
    # Remove empty lines
    sed -i '/=$/d' "$temp_vars_file"
    
    echo "$temp_vars_file"
}

# Function to extract variables from GKE workflow
extract_gke_vars() {
    local workflow_file="$1"
    local temp_vars_file="/tmp/temp_gke_vars_$$.txt"
    
    print_info "Extracting GKE variables from: $workflow_file" >&2
    
    # Extract variables using yq
    {
        yq eval '.jobs.deploy.with.chart_oci_path // ""' "$workflow_file" | sed 's/^/CHART_OCI_PATH=/'
        yq eval '.jobs.deploy.with.chart_version // ""' "$workflow_file" | sed 's/^/CHART_VERSION=/'
        yq eval '.jobs.build.with.gcp_artifact_registry_host // ""' "$workflow_file" | sed 's/^/GCP_ARTIFACT_REGISTRY_HOST=/'
        yq eval '.jobs.build.with.gcp_repository // ""' "$workflow_file" | sed 's/^/GCP_REPOSITORY=/'
        yq eval '.jobs.deploy.with.namespace // ""' "$workflow_file" | sed 's/^/NAMESPACE=/'
        yq eval '.jobs.build.with.slack_channel // ""' "$workflow_file" | sed 's/^/SLACK_CHANNEL=/'
        yq eval '.jobs.deploy.with.values_file // ""' "$workflow_file" | sed 's/^/VALUES_FILE=/'
    } > "$temp_vars_file"
    
    # Remove empty lines
    sed -i '/=$/d' "$temp_vars_file"
    
    echo "$temp_vars_file"
}

# Function to save variables to local env files
save_vars_to_local_files() {
    local vars_file="$1"
    local workflow_type="$2"
    local original_dir="$3"
    local repo_name="$4"
    
    print_info "Saving extracted variables to local environment files"
    
    # NOTE: This function is deprecated - we don't save to local files anymore
    # Variables are extracted fresh for each repository and sent directly to GitHub
    print_info "Variables extracted for $repo_name (not saved locally)"
}

# Note: PR creation and branch management is now handled in process_branch_workflow

# Function to update workflow tags to v1.2.0
update_workflow_tags() {
    local workflow_file="$1"
    
    print_info "Checking workflow tags in: $workflow_file"
    
    # Check if file contains any workflow version tags
    if grep -q "@workflow/v1\.[0-9]\.[0-9]" "$workflow_file"; then
        # Check if all tags are already v1.3.0
        local total_tags=$(grep -c "@workflow/v1\.[0-9]\.[0-9]" "$workflow_file")
        local v13_tags=$(grep -c "@workflow/v1\.3\.0" "$workflow_file" 2>/dev/null || echo 0)
        
        if [ "$total_tags" -eq "$v13_tags" ]; then
            print_info "All workflow tags already at version v1.3.0 - no update needed"
            return 1  # No update needed
        else
            # Update all existing tags to v1.3.0
            sed -i 's/@workflow\/v1\.[0-9]\.[0-9]/@workflow\/v1.3.0/g' "$workflow_file"
            print_success "Updated all workflow tags to @workflow/v1.3.0"
            return 0  # Tags were updated
        fi
    else
        print_info "No workflow version tags found"
        return 1  # No update needed
    fi
}

# Function to create GitHub environment variables
create_github_env_vars() {
    local repo_owner="$1"
    local repo_name="$2"
    local environment="$3"
    local vars_file="$4"
    
    print_info "========================================="
    print_info "Creating GitHub environment variables for $environment environment"
    print_info "========================================="
    
    # Read variables from file and create them
    while IFS='=' read -r key value; do
        if [ -n "$key" ] && [ -n "$value" ]; then
            print_info "Setting variable: $key"
            gh variable set "$key" --body "$value" --env "$environment" --repo "$repo_owner/$repo_name"
        fi
    done < "$vars_file"
}

# Function to create GitHub environment secrets
create_github_env_secrets() {
    local repo_owner="$1"
    local repo_name="$2"
    local environment="$3"
    local secrets_file="$4"
    
    print_info "========================================="
    print_info "Creating GitHub environment secrets for $environment environment"
    print_info "========================================="
    
    # Debug: show file contents
    print_info "File contents for $secrets_file:"
    cat "$secrets_file" >&2
    
    # Read secrets from file and create them
    while IFS='=' read -r key value || [ -n "$key" ]; do
        # Remove any carriage returns and whitespace
        key=$(echo "$key" | tr -d '\r' | xargs)
        value=$(echo "$value" | tr -d '\r' | xargs)
        
        print_info "Processing line: key='$key', value='$value'" >&2
        
        if [ -n "$key" ] && [ -n "$value" ]; then
            print_info "Setting secret: $key"
            echo "$value" | gh secret set "$key" --env "$environment" --repo "$repo_owner/$repo_name"
        else
            print_warning "Skipping empty key or value: key='$key', value='$value'"
        fi
    done < "$secrets_file"
}

# Removed service account key logic as we have moved to OIDC

# Function to create repository-wide secrets
create_repo_secrets() {
    local repo_owner="$1"
    local repo_name="$2"
    local secrets_file="$3"
    
    print_info "Creating repository-wide secrets from: $secrets_file"
    
    # Debug: show file contents
    print_info "File contents:"
    cat "$secrets_file" >&2
    
    # Read secrets from file and create them at repository level
    while IFS='=' read -r key value || [ -n "$key" ]; do
        # Remove any carriage returns and whitespace
        key=$(echo "$key" | tr -d '\r' | xargs)
        value=$(echo "$value" | tr -d '\r' | xargs)
        
        print_info "Processing line: key='$key', value='$value'" >&2
        
        if [ -n "$key" ] && [ -n "$value" ]; then
            print_info "Setting repository secret: $key"
            echo "$value" | gh secret set "$key" --repo "$repo_owner/$repo_name"
        else
            print_warning "Skipping empty key or value: key='$key', value='$value'"
        fi
    done < "$secrets_file"
}

# Function to add deployment-type specific environment secrets
add_deployment_specific_secrets() {
    local repo_owner="$1"
    local repo_name="$2"
    local deployment_type="$3"
    
    print_info "Adding environment secrets for $deployment_type deployment"
    
    if [ "$deployment_type" = "gke" ]; then
        # For GKE: Add ALL secrets from environment files
        if [ -f "dev/dev_secrets.env" ]; then
            print_info "Processing ALL dev environment secrets for GKE deployment"
            create_github_env_secrets "$repo_owner" "$repo_name" "dev" "dev/dev_secrets.env"
        else
            print_warning "dev/dev_secrets.env not found"
        fi
        
        if [ -f "qa/qa_secrets.env" ]; then
            print_info "Processing ALL qa environment secrets for GKE deployment"
            create_github_env_secrets "$repo_owner" "$repo_name" "qa" "qa/qa_secrets.env"
        else
            print_warning "qa/qa_secrets.env not found"
        fi
        
        if [ -f "main/main_secrets.env" ]; then
            print_info "Processing ALL main environment secrets for GKE deployment"
            create_github_env_secrets "$repo_owner" "$repo_name" "main" "main/main_secrets.env"
        else
            print_warning "main/main_secrets.env not found"
        fi
    else
        # For CloudRun: Add ONLY PROJECT_ID
        if [ -f "dev/dev_secrets.env" ]; then
            print_info "Processing PROJECT_ID from dev environment secrets for CloudRun deployment"
            local project_id=$(grep "^PROJECT_ID=" "dev/dev_secrets.env" | cut -d'=' -f2)
            if [ -n "$project_id" ]; then
                echo "$project_id" | gh secret set "PROJECT_ID" --env "dev" --repo "$repo_owner/$repo_name"
                print_success "PROJECT_ID secret added to dev environment: $project_id"
            fi
        else
            print_warning "dev/dev_secrets.env not found"
        fi
        
        if [ -f "qa/qa_secrets.env" ]; then
            print_info "Processing PROJECT_ID from qa environment secrets for CloudRun deployment"
            local project_id=$(grep "^PROJECT_ID=" "qa/qa_secrets.env" | cut -d'=' -f2)
            if [ -n "$project_id" ]; then
                echo "$project_id" | gh secret set "PROJECT_ID" --env "qa" --repo "$repo_owner/$repo_name"
                print_success "PROJECT_ID secret added to qa environment: $project_id"
            fi
        else
            print_warning "qa/qa_secrets.env not found"
        fi
        
        if [ -f "main/main_secrets.env" ]; then
            print_info "Processing PROJECT_ID from main environment secrets for CloudRun deployment"
            local project_id=$(grep "^PROJECT_ID=" "main/main_secrets.env" | cut -d'=' -f2)
            if [ -n "$project_id" ]; then
                echo "$project_id" | gh secret set "PROJECT_ID" --env "main" --repo "$repo_owner/$repo_name"
                print_success "PROJECT_ID secret added to main environment: $project_id"
            fi
        else
            print_warning "main/main_secrets.env not found"
        fi
    fi
}

# Function to create helm/values.qa.yaml for GKE repositories
create_helm_values_qa() {
    local workflow_file="$1"
    local workflow_type="$2"
    
    if [ "$workflow_type" = "gke" ]; then
        print_info "Creating helm/values.qa.yaml for GKE repository"
        
        # Check if helm directory exists
        if [ -d "helm" ]; then
            # Check if values.dev.yaml exists
            if [ -f "helm/values.dev.yaml" ]; then
                # Copy values.dev.yaml to values.qa.yaml
                cp "helm/values.dev.yaml" "helm/values.qa.yaml"
                print_success "Created helm/values.qa.yaml from values.dev.yaml"
                return 0
            else
                print_warning "helm/values.dev.yaml not found"
                return 1
            fi
        else
            print_warning "helm directory not found"
            return 1
        fi
    fi
    
    return 0
}

# Function to create and push QA branch from dev
create_qa_branch() {
    local clone_dir="$1"
    local repo_owner="$2"
    local repo_name="$3"
    
    print_info "Creating QA branch from updated dev branch"
    
    # Store current directory
    local current_dir=$(pwd)
    
    # Set environment variables to prevent prompts
    export GIT_TERMINAL_PROMPT=0
    export GIT_ASKPASS=/bin/echo
    
    # Check if we need to change directory
    if [ "$current_dir" != "$clone_dir" ]; then
        # Change to cloned repo directory
        cd "$clone_dir" 2>/dev/null || {
            print_error "Failed to change to directory: $clone_dir"
            return 1
        }
    fi
    
    # Configure git to use gh for this repository
    git config credential.helper "!gh auth git-credential"
    
    # Pull latest dev changes (after PR merge)
    git checkout dev 2>/dev/null
    GIT_TERMINAL_PROMPT=0 git pull origin dev 2>/dev/null
    
    # Check if qa branch already exists remotely
    if git ls-remote --heads origin qa | grep -q qa; then
        print_info "QA branch already exists remotely, checking out and updating"
        git checkout qa 2>/dev/null || git checkout -b qa origin/qa 2>/dev/null
        git merge dev --no-edit 2>/dev/null
        GIT_TERMINAL_PROMPT=0 git push origin qa 2>/dev/null
    else
        print_info "Creating new QA branch from dev"
        git checkout -b qa 2>/dev/null
        
        # Push qa branch to remote with --set-upstream
        if GIT_TERMINAL_PROMPT=0 git push --set-upstream origin qa 2>/dev/null; then
            print_success "QA branch created and pushed successfully"
        else
            print_warning "Failed to push QA branch"
        fi
    fi
    
    # Return to original directory if we changed
    if [ "$current_dir" != "$clone_dir" ]; then
        cd "$current_dir" > /dev/null
    fi
}

# Note: Branch-specific workflow processing is now integrated into process_workflows function

# Function to process workflow files
process_workflows() {
    local clone_dir="$1"
    local repo_owner="$2"
    local repo_name="$3"
    
    # Get the absolute path to avoid issues
    local abs_clone_dir=$(realpath "$clone_dir")
    
    # Change to the cloned repository directory
    cd "$abs_clone_dir"
    
    # First, check if dev branch exists and has valid workflow
    if git show-ref --verify --quiet refs/remotes/origin/dev; then
        print_info "Checking dev branch for workflows"
        git checkout dev 2>/dev/null
        
        # Check if workflow directory exists
        local workflows_dir=".github/workflows"
        if [ ! -d "$workflows_dir" ]; then
            print_warning "No .github/workflows directory found on dev branch"
            cd - > /dev/null
            return 1
        fi
        
        # Look for main.yaml or main.yml
        local main_workflow=""
        if [ -f "$workflows_dir/main.yaml" ]; then
            main_workflow="$workflows_dir/main.yaml"
        elif [ -f "$workflows_dir/main.yml" ]; then
            main_workflow="$workflows_dir/main.yml"
        fi
        
        if [ -z "$main_workflow" ]; then
            print_warning "No main.yaml or main.yml found on dev branch"
            cd - > /dev/null
            return 1
        fi
        
        print_info "Found workflow: $(basename "$main_workflow") on dev branch"
        
        # Detect workflow type
        local workflow_type=$(detect_workflow_type "$main_workflow")
        print_info "Detected workflow type: $workflow_type"
        
        if [ "$workflow_type" = "unknown" ]; then
            print_warning "Unknown workflow type on dev branch"
            cd - > /dev/null
            return 1
        fi
        
        # Store workflow info for environment setup
        DETECTED_WORKFLOW_TYPE="$workflow_type"
        
        # Extract variables for environment setup
        if [ "$workflow_type" = "cloudrun" ]; then
            EXTRACTED_VARS_FILE=$(extract_cloudrun_vars "$main_workflow")
        elif [ "$workflow_type" = "gke" ]; then
            EXTRACTED_VARS_FILE=$(extract_gke_vars "$main_workflow")
        fi
        
        # Store whether tags, OIDC config, or with blocks need updating for later PR creation (but don't modify yet)
        DEV_TAGS_UPDATED=false
        
        # Check if any workflow tags exist that are not v1.3.0
        local needs_tag_update=false
        if grep -q "@workflow/v1\.[0-9]\.[0-9]" "$main_workflow"; then
            # Check if all tags are already v1.3.0
            local non_v13_tags=$(grep -c "@workflow/v1\.[0-2]\.[0-9]" "$main_workflow" 2>/dev/null || echo "0")
            local v14_plus_tags=$(grep -c "@workflow/v1\.[4-9]\.[0-9]" "$main_workflow" 2>/dev/null || echo "0")
            # Ensure we have clean integer values
            non_v13_tags=$(echo "$non_v13_tags" | tr -d '\n\r ')
            v14_plus_tags=$(echo "$v14_plus_tags" | tr -d '\n\r ')
            if [ "$non_v13_tags" -gt "0" ] || [ "$v14_plus_tags" -gt "0" ]; then
                needs_tag_update=true
                print_info "Dev workflow has tags that need updating to v1.3.0"
            else
                print_info "All workflow tags already at version v1.3.0 on dev branch"
            fi
        else
            print_info "No workflow version tags found on dev branch"
        fi
        
        # Check if OIDC permissions are missing
        local needs_oidc_update=false
        if ! grep -A2 "build:" "$main_workflow" | grep -q "permissions:" || \
           ! grep -A2 "deploy:" "$main_workflow" | grep -q "permissions:"; then
            needs_oidc_update=true
            print_info "Dev workflow needs OIDC permissions added"
        else
            print_info "OIDC permissions already present on dev branch"
        fi
        
        # Check if with blocks exist with actual variables OR if our comment lines are missing
        local needs_with_removal=false
        if grep -q "^    with:" "$main_workflow" && grep -q "^      [a-z]" "$main_workflow"; then
            # Has actual with blocks with variables that need to be removed
            needs_with_removal=true
            print_info "Dev workflow has 'with' blocks with variables that need to be replaced with comments"
        elif ! grep -q "# with: # Variables:" "$main_workflow"; then
            # Doesn't have our comment lines yet
            needs_with_removal=true
            print_info "Dev workflow needs variable comment lines added"
        else
            print_info "'with' blocks already replaced with comment lines on dev branch"
        fi
        
        # Set flag if any update is needed
        if [ "$needs_tag_update" = "true" ] || [ "$needs_oidc_update" = "true" ] || [ "$needs_with_removal" = "true" ]; then
            DEV_TAGS_UPDATED=true
            print_info "Dev workflow needs updates - will create PR after environment setup"
        fi
        
        # Now check if main branch exists and has workflow
        if git show-ref --verify --quiet refs/remotes/origin/main; then
            print_info "Checking main branch for workflows"
            git checkout main 2>/dev/null
            
            # Check if main has workflow
            if [ -f "$workflows_dir/main.yaml" ] || [ -f "$workflows_dir/main.yml" ]; then
                local main_workflow_file=""
                [ -f "$workflows_dir/main.yaml" ] && main_workflow_file="$workflows_dir/main.yaml"
                [ -f "$workflows_dir/main.yml" ] && main_workflow_file="$workflows_dir/main.yml"
                
                # Store whether main tags, OIDC config, or with blocks need updating for later PR creation (but don't modify yet)
                MAIN_TAGS_UPDATED=false
                
                # Check if any workflow tags exist that are not v1.3.0
                local needs_tag_update=false
                if grep -q "@workflow/v1\.[0-9]\.[0-9]" "$main_workflow_file"; then
                    # Check if all tags are already v1.3.0
                    local non_v13_tags=$(grep -c "@workflow/v1\.[0-2]\.[0-9]" "$main_workflow_file" 2>/dev/null || echo "0")
                    local v14_plus_tags=$(grep -c "@workflow/v1\.[4-9]\.[0-9]" "$main_workflow_file" 2>/dev/null || echo "0")
                    # Ensure we have clean integer values
                    non_v13_tags=$(echo "$non_v13_tags" | tr -d '\n\r ')
                    v14_plus_tags=$(echo "$v14_plus_tags" | tr -d '\n\r ')
                    if [ "$non_v13_tags" -gt "0" ] || [ "$v14_plus_tags" -gt "0" ]; then
                        needs_tag_update=true
                        print_info "Main workflow has tags that need updating to v1.3.0"
                    else
                        print_info "All workflow tags already at version v1.3.0 on main branch"
                    fi
                else
                    print_info "No workflow version tags found on main branch"
                fi
                
                # Check if OIDC permissions are missing
                local needs_oidc_update=false
                if ! grep -A2 "build:" "$main_workflow_file" | grep -q "permissions:" || \
                   ! grep -A2 "deploy:" "$main_workflow_file" | grep -q "permissions:"; then
                    needs_oidc_update=true
                    print_info "Main workflow needs OIDC permissions added"
                else
                    print_info "OIDC permissions already present on main branch"
                fi
                
                # Check if with blocks exist with actual variables OR if our comment lines are missing
                local needs_with_removal=false
                if grep -q "^    with:" "$main_workflow_file" && grep -q "^      [a-z]" "$main_workflow_file"; then
                    # Has actual with blocks with variables that need to be removed
                    needs_with_removal=true
                    print_info "Main workflow has 'with' blocks with variables that need to be replaced with comments"
                elif ! grep -q "# with: # Variables:" "$main_workflow_file"; then
                    # Doesn't have our comment lines yet
                    needs_with_removal=true
                    print_info "Main workflow needs variable comment lines added"
                else
                    print_info "'with' blocks already replaced with comment lines on main branch"
                fi
                
                # Set flag if any update is needed
                if [ "$needs_tag_update" = "true" ] || [ "$needs_oidc_update" = "true" ] || [ "$needs_with_removal" = "true" ]; then
                    MAIN_TAGS_UPDATED=true
                    print_info "Main workflow needs updates - will create PR after environment setup"
                fi
            else
                print_info "Main branch doesn't have a workflow file"
            fi
        else
            print_info "No main branch found"
        fi
        
        print_success "Dev branch processed successfully"
    else
        print_warning "No dev branch found - skipping repository"
        cd - > /dev/null
        return 1
    fi
    
    # Return to original directory
    cd - > /dev/null
    return 0
}

# Function to setup environment secrets and variables
setup_environment_secrets() {
    local repo_owner="$1"
    local repo_name="$2"
    
    print_info "Setting up environment secrets and variables"
    
    # Create environments if they don't exist
    gh api --method PUT "repos/$repo_owner/$repo_name/environments/dev" || true
    gh api --method PUT "repos/$repo_owner/$repo_name/environments/qa" || true
    gh api --method PUT "repos/$repo_owner/$repo_name/environments/main" || true
    
    # Add repository-wide secrets from repo_secrets.env
    if [ -f "repo_secrets.env" ]; then
        create_repo_secrets "$repo_owner" "$repo_name" "repo_secrets.env"
    fi
    
    # Removed service account keys setup as we have moved to OIDC
    
    # Note: We don't add variables from local files anymore
    # Variables are extracted fresh for each repository
}

# Function to check if repository should be excluded
is_repo_excluded() {
    local repo_name="$1"
    local excluded_repos=(
        "proto-definitions"
        "reusable-workflows-and-charts"
        "gcp-migration-terraform"
        "sample-app"
        "voice-ruh-proto-definitions"
        "reusable-security-pipelines"
        "integration-test"
        "livekit-backend"
        "mcp-server-deployment"
        "workflow-node-service"
        "database-synchronization"
        "ruh-fe"
    )
    
    for excluded in "${excluded_repos[@]}"; do
        if [ "$repo_name" = "$excluded" ]; then
            return 0  # Repository is excluded
        fi
    done
    
    return 1  # Repository is not excluded
}

# Function to generate repository list
generate_repo_list() {
    local org="$1"
    local repo_list_file="repolist.txt"
    local temp_list_file="temp_repolist.txt"
    
    print_info "Generating repository list for organization: $org"
    
    # Generate repository list using GitHub CLI
    if gh repo list "$org" --limit 200 --json name --jq '.[].name' > "$temp_list_file"; then
        # Filter out excluded repositories
        > "$repo_list_file"  # Clear the file
        while IFS= read -r repo_name || [ -n "$repo_name" ]; do
            if ! is_repo_excluded "$repo_name"; then
                echo "$repo_name" >> "$repo_list_file"
            else
                print_info "Excluding repository: $repo_name"
            fi
        done < "$temp_list_file"
        
        # Clean up temp file
        rm -f "$temp_list_file"
        
        # Count lines more reliably (handles files without trailing newline)
        local repo_count=$(grep -c . "$repo_list_file" 2>/dev/null || echo 0)
        print_success "Generated filtered repository list with $repo_count repositories"
        print_info "Repository list saved to: $repo_list_file"
        return 0
    else
        print_error "Failed to generate repository list"
        return 1
    fi
}

# Function to check if repository is in voice repo list
is_voice_repo() {
    local repo_name="$1"
    local voice_list_file="voice_repo_list.txt"
    
    if [ -f "$voice_list_file" ]; then
        # Check if repo name exists in voice list (excluding the REPO_URL line)
        if grep -q "^${repo_name}$" "$voice_list_file"; then
            return 0  # It's a voice repo
        fi
    fi
    
    return 1  # Not a voice repo
}

# Function to get voice repo URL
get_voice_repo_url() {
    local voice_list_file="voice_repo_list.txt"
    
    if [ -f "$voice_list_file" ]; then
        # Extract the REPO_URL from voice_repo_list.txt
        local voice_url=$(grep "^REPO_URL=" "$voice_list_file" | cut -d'=' -f2-)
        if [ -n "$voice_url" ]; then
            echo "$voice_url"
            return 0
        fi
    fi
    
    return 1
}

# Function to temporarily update repo_secrets.env for voice repos
update_repo_secrets_for_voice() {
    local repo_name="$1"
    local backup_file="repo_secrets.env.backup"
    
    # Create backup of original repo_secrets.env
    cp "repo_secrets.env" "$backup_file"
    
    if is_voice_repo "$repo_name"; then
        local voice_url=$(get_voice_repo_url)
        if [ -n "$voice_url" ]; then
            print_info "Using voice REPO_URL for $repo_name: $voice_url"
            # Update REPO_URL in repo_secrets.env
            sed -i "s|^REPO_URL=.*|REPO_URL=$voice_url|" "repo_secrets.env"
            return 0
        fi
    fi
    
    return 1
}

# Function to restore original repo_secrets.env
restore_repo_secrets() {
    local backup_file="repo_secrets.env.backup"
    
    if [ -f "$backup_file" ]; then
        mv "$backup_file" "repo_secrets.env"
        print_info "Restored original repo_secrets.env"
    fi
}

# Function to process a single repository
process_single_repository() {
    local repo_name="$1"
    local repo_owner="$2"
    local batch_mode="${3:-false}"
    
    print_info "========================================="
    print_info "Processing repository: $repo_owner/$repo_name"
    print_info "========================================="
    
    # Check and update repo_secrets.env if it's a voice repo
    local is_voice_updated=false
    if update_repo_secrets_for_voice "$repo_name"; then
        is_voice_updated=true
    fi
    
    local repo_url="https://github.com/$repo_owner/$repo_name.git"
    
    # Clone repository
    if ! clone_repository "$repo_url" "$repo_name"; then
        print_error "Failed to clone repository: $repo_name"
        # Restore original repo_secrets.env if it was updated
        if [ "$is_voice_updated" = "true" ]; then
            restore_repo_secrets
        fi
        return 1
    fi
    
    local clone_dir="tmp/$repo_name"
    
    # Process workflows (this will extract variables)
    if ! process_workflows "$clone_dir" "$repo_owner" "$repo_name"; then
        print_warning "No valid workflows found for: $repo_name"
        rm -rf "$clone_dir"
        # Restore original repo_secrets.env if it was updated
        if [ "$is_voice_updated" = "true" ]; then
            restore_repo_secrets
        fi
        # Return success to continue with next repo
        return 0
    fi
    
    # If we extracted variables, proceed with complete workflow
    if [ -n "$DETECTED_WORKFLOW_TYPE" ] && [ -n "$EXTRACTED_VARS_FILE" ]; then
        print_info "Proceeding with complete workflow for $DETECTED_WORKFLOW_TYPE deployment"
        
        # STEP 1: First setup GitHub environments with basic secrets
        print_info "Step 1: Setting up GitHub environment secrets BEFORE merging PR"
        
        # Create environments if they don't exist
        gh api --method PUT "repos/$repo_owner/$repo_name/environments/dev" || true
        gh api --method PUT "repos/$repo_owner/$repo_name/environments/qa" || true
        gh api --method PUT "repos/$repo_owner/$repo_name/environments/main" || true
        
        # Add repository-wide secrets from repo_secrets.env
        if [ -f "repo_secrets.env" ]; then
            create_repo_secrets "$repo_owner" "$repo_name" "repo_secrets.env"
        fi
        
        # Removed service account keys setup as we have moved to OIDC
        
        # Add deployment-specific environment secrets
        if [ -n "$DETECTED_WORKFLOW_TYPE" ]; then
            add_deployment_specific_secrets "$repo_owner" "$repo_name" "$DETECTED_WORKFLOW_TYPE"
        fi
        
        # STEP 2: Add extracted variables to GitHub environments with environment-specific values
        print_info "Step 2: Adding extracted variables to GitHub environments"
        
        # Change to the cloned repo directory to access the extracted vars file
        cd "$clone_dir"
        
        if [ "$DETECTED_WORKFLOW_TYPE" = "gke" ]; then
            # For GKE, create environment-specific variable files and add them
            local dev_vars_file="/tmp/temp_dev_vars_$$.txt"
            local qa_vars_file="/tmp/temp_qa_vars_$$.txt"
            local main_vars_file="/tmp/temp_main_vars_$$.txt"
            
            # Create dev-specific variables (replace GitHub context variables)
            sed -e 's/\${{ github\.ref_name }}/dev/g' \
                -e 's/\${{ github\.event\.repository\.name }}/'$repo_name'/g' \
                "$EXTRACTED_VARS_FILE" > "$dev_vars_file"
            create_github_env_vars "$repo_owner" "$repo_name" "dev" "$dev_vars_file"
            
            # Create qa-specific variables
            # For GKE: change namespace to end with -qa and values_file to values.qa.yaml
            sed -e 's/\${{ github\.ref_name }}/qa/g' \
                -e 's/\${{ github\.event\.repository\.name }}/'$repo_name'/g' \
                "$EXTRACTED_VARS_FILE" | \
            awk -F= '
                /^NAMESPACE=/ {
                    # Replace -dev or -main suffix with -qa
                    gsub(/-dev$/, "-qa", $2)
                    gsub(/-main$/, "-qa", $2)
                    print $1 "=" $2
                    next
                }
                /^VALUES_FILE=/ {
                    # Always use values.qa.yaml for QA
                    print $1 "=values.qa.yaml"
                    next
                }
                { print }
            ' > "$qa_vars_file"
            create_github_env_vars "$repo_owner" "$repo_name" "qa" "$qa_vars_file"
            
            # Create main-specific variables (replace GitHub context variables)
            sed -e 's/\${{ github\.ref_name }}/main/g' \
                -e 's/\${{ github\.event\.repository\.name }}/'$repo_name'/g' \
                "$EXTRACTED_VARS_FILE" > "$main_vars_file"
            create_github_env_vars "$repo_owner" "$repo_name" "main" "$main_vars_file"
            
            # Clean up temp files
            rm -f "$dev_vars_file" "$qa_vars_file" "$main_vars_file"
        else
            # For CloudRun, create variables for dev, qa and main environments
            local dev_vars_file="/tmp/temp_dev_vars_$$.txt"
            local qa_vars_file="/tmp/temp_qa_vars_$$.txt"
            local main_vars_file="/tmp/temp_main_vars_$$.txt"
            
            # Create dev-specific variables (replace GitHub context variables)
            sed -e 's/\${{ github\.ref_name }}/dev/g' \
                -e 's/\${{ github\.event\.repository\.name }}/'$repo_name'/g' \
                "$EXTRACTED_VARS_FILE" > "$dev_vars_file"
            create_github_env_vars "$repo_owner" "$repo_name" "dev" "$dev_vars_file"
            
            # Create qa-specific variables
            # For CloudRun: change deploy_name to reponame-qa
            sed -e 's/\${{ github\.ref_name }}/qa/g' \
                -e 's/\${{ github\.event\.repository\.name }}/'$repo_name'/g' \
                "$EXTRACTED_VARS_FILE" | \
            awk -F= '
                /^DEPLOY_NAME=/ {
                    # Ensure deploy_name ends with -qa
                    gsub(/-dev$/, "-qa", $2)
                    gsub(/-main$/, "-qa", $2)
                    # If no suffix, add -qa
                    if ($2 !~ /-qa$/) {
                        $2 = $2 "-qa"
                    }
                    print $1 "=" $2
                    next
                }
                { print }
            ' > "$qa_vars_file"
            create_github_env_vars "$repo_owner" "$repo_name" "qa" "$qa_vars_file"
            
            # Create main-specific variables (replace GitHub context variables)
            sed -e 's/\${{ github\.ref_name }}/main/g' \
                -e 's/\${{ github\.event\.repository\.name }}/'$repo_name'/g' \
                "$EXTRACTED_VARS_FILE" > "$main_vars_file"
            create_github_env_vars "$repo_owner" "$repo_name" "main" "$main_vars_file"
            
            # Clean up temp files
            rm -f "$dev_vars_file" "$qa_vars_file" "$main_vars_file"
        fi
        
        # Return to original directory
        cd "$ORIGINAL_DIR"
        
        print_success "GitHub environments are now ready with all variables and secrets!"
        
        # STEP 3: Now create PRs after environment setup is complete
        print_info "Step 3: Creating PRs after environment setup (pipeline-safe)"
        
        # Change to cloned repo directory for PR creation
        cd "$clone_dir"
        
        # Create PR for dev branch if tags were updated
        if [ "$DEV_TAGS_UPDATED" = "true" ]; then
            print_info "Creating PR for dev branch workflow updates"
            git checkout dev 2>/dev/null
            
            # Create feature branch for dev
            local dev_branch_name="feature/update-workflow-tags-dev-$(date +%Y%m%d-%H%M%S)"
            print_info "Creating feature branch: $dev_branch_name from dev"
            git checkout -b "$dev_branch_name" 2>/dev/null
            
            # Now actually update the workflow tags
            local workflow_file=".github/workflows/main.yaml"
            [ ! -f "$workflow_file" ] && workflow_file=".github/workflows/main.yml"
            
            if [ -f "$workflow_file" ]; then
                # Update all workflow tags to v1.3.0 (handles both v1.x.0 and v1.x.x patterns)
                sed -i 's/@workflow\/v1\.[0-9]\.[0-9]/@workflow\/v1.3.0/g' "$workflow_file"
                
                # Add qa branch to the branches list if not already present
                if ! grep -q "\- qa" "$workflow_file"; then
                    # Add qa branch after dev in the branches list
                    sed -i '/branches:/,/^[^ ]/ {
                        /- dev$/a\      - qa
                    }' "$workflow_file"
                    print_success "Added qa branch to workflow triggers"
                fi
                
                # For GKE repositories, create helm/values.qa.yaml
                if [ "$DETECTED_WORKFLOW_TYPE" = "gke" ]; then
                    create_helm_values_qa "$workflow_file" "$DETECTED_WORKFLOW_TYPE"
                    # Stage the new helm file if it was created
                    if [ -f "helm/values.qa.yaml" ]; then
                        git add helm/values.qa.yaml
                    fi
                fi
                
                # Add OIDC permissions to build job if not already present
                if ! grep -q "permissions:" "$workflow_file" || ! grep -A2 "build:" "$workflow_file" | grep -q "permissions:"; then
                    # Add permissions after the build job declaration
                    sed -i '/^  build:$/a\    permissions:\n      contents: read\n      id-token: write  # Required for OIDC' "$workflow_file"
                    print_success "Added OIDC permissions to build job"
                fi
                
                # Add OIDC permissions to deploy job if not already present
                if ! grep -A2 "deploy:" "$workflow_file" | grep -q "permissions:"; then
                    # Add permissions after the deploy job declaration
                    sed -i '/^  deploy:$/a\    permissions:\n      contents: read\n      id-token: write  # Required for OIDC' "$workflow_file"
                    print_success "Added OIDC permissions to deploy job"
                fi
                
                # Remove "with" blocks and replace with comments based on workflow type
                if [ "$DETECTED_WORKFLOW_TYPE" = "cloudrun" ]; then
                    # For CloudRun workflows - use awk for reliable processing
                    awk '
                    BEGIN { in_build = 0; in_deploy = 0; in_with = 0; skip_lines = 0 }
                    
                    /^  build:/ { in_build = 1; in_deploy = 0; print; next }
                    /^  deploy:/ { in_build = 0; in_deploy = 1; print; next }
                    /^  [a-z]+:/ && !/^  (build|deploy):/ { in_build = 0; in_deploy = 0; in_with = 0; print; next }
                    
                    /^    with:/ {
                        if (in_build) {
                            print
                            print "      cloudrun: true"
                            print "    # with: # Variables: gcp_repository, gcp_artifact_registry_host, slack_channel"
                            in_with = 1
                            skip_lines = 1
                            next
                        } else if (in_deploy) {
                            print "    # with: # Variables: deploy_name, region, port, memory, cpu, min_instances, slack_channel"
                            in_with = 1
                            skip_lines = 1
                            next
                        }
                    }
                    
                    /^    [a-z]/ && !/^      / {
                        if (skip_lines) {
                            skip_lines = 0
                            in_with = 0
                        }
                    }
                    
                    {
                        if (!skip_lines) print
                        else if (/^      /) next
                        else { skip_lines = 0; in_with = 0; print }
                    }
                    ' "$workflow_file" > "${workflow_file}.tmp" && mv "${workflow_file}.tmp" "$workflow_file"
                    
                    print_success "Preserved cloudrun: true and removed other CloudRun variables"
                    
                elif [ "$DETECTED_WORKFLOW_TYPE" = "gke" ]; then
                    # For GKE workflows
                    # Replace build job's with block
                    sed -i '/^  build:$/,/^  [a-z]/ {
                        /^    with:/,/^    [a-z]/ {
                            /^    with:/c\    # with: # Variables: gcp_repository, gcp_artifact_registry_host, slack_channel
                            /^      /d
                        }
                    }' "$workflow_file"
                    
                    # Replace deploy job's with block
                    sed -i '/^  deploy:$/,/^[a-z]/ {
                        /^    with:/,/^    [a-z]/ {
                            /^    with:/c\    # with: # Variables: namespace, values_file, chart_oci_path, chart_version, gcp_artifact_registry_host, slack_channel
                            /^      /d
                        }
                    }' "$workflow_file"
                    print_success "Replaced 'with' blocks with GKE variable comments"
                fi
                
                print_success "Updated all workflow tags to v1.3.0, added OIDC permissions, and replaced with blocks in $workflow_file"
            fi
            
            # Configure git to use gh for this repository
            git config credential.helper "!gh auth git-credential"
            
            # Stage and commit changes
            git add .github/workflows/
            local dev_commit_message="Update workflow to v1.3.0 with OIDC, QA branch, and environment variables on dev branch

- Updated workflow tags to @workflow/v1.3.0 (from earlier versions)
- Added qa branch to workflow triggers
- Added OIDC permissions (id-token: write) to build and deploy jobs
- Replaced 'with' blocks with comments listing required environment variables
- GitHub environments are configured with all secrets and variables (dev, qa, main)
- Pipeline is ready to work after merge with OIDC authentication"
            
            # Add note about helm/values.qa.yaml for GKE
            if [ "$DETECTED_WORKFLOW_TYPE" = "gke" ] && [ -f "helm/values.qa.yaml" ]; then
                dev_commit_message="$dev_commit_message
- Created helm/values.qa.yaml for QA environment"
            fi
            
            if git commit -m "$dev_commit_message" 2>/dev/null; then
                print_success "Committed changes on branch: $dev_branch_name"
                
                # Push the branch with authentication
                GIT_TERMINAL_PROMPT=0 git push -u origin "$dev_branch_name" 2>/dev/null
                
                # Create PR
                local dev_pr_title="Update workflow to v1.3.0 with OIDC, QA branch, and environment variables on dev branch"
                local dev_pr_body="## Changes Made

- ✅ Updated workflow tags to \`@workflow/v1.3.0\` (from earlier versions)
- ✅ Added \`qa\` branch to workflow triggers
- ✅ Added OIDC permissions to build and deploy jobs:
  - \`contents: read\`
  - \`id-token: write\` (Required for OIDC authentication)
- ✅ Replaced 'with' blocks with comments listing required environment variables
  - Variables are now configured in GitHub environments (dev/qa/main)
- ✅ Target branch: \`dev\`
- ✅ GitHub environment variables and secrets are already configured for all environments
- ✅ Pipeline will work correctly after merge with OIDC authentication
- ✅ QA branch will be created automatically after merge"
                
                # Add note about helm/values.qa.yaml for GKE
                if [ "$DETECTED_WORKFLOW_TYPE" = "gke" ] && [ -f "helm/values.qa.yaml" ]; then
                    dev_pr_body="$dev_pr_body
- ✅ Created \`helm/values.qa.yaml\` for QA environment"
                fi
                
                dev_pr_body="$dev_pr_body

## Workflow Type
- Type: $DETECTED_WORKFLOW_TYPE

## ✅ Safe to Merge
All environment variables and secrets have been configured before creating this PR."
                
                if gh pr create --title "$dev_pr_title" --body "$dev_pr_body" --base "dev" --head "$dev_branch_name" 2>/dev/null; then
                    print_success "Pull request created for dev branch"
                    
                    # Auto-merge the PR
                    print_info "Auto-merging pull request to dev..."
                    if gh pr merge --merge --delete-branch 2>/dev/null; then
                        print_success "Pull request merged to dev successfully!"
                        
                        # Create and push QA branch from updated dev
                        print_info "Creating QA branch from merged dev branch"
                        # We're already in the clone_dir, so just pass current directory
                        create_qa_branch "$(pwd)" "$repo_owner" "$repo_name"
                    else
                        print_warning "Failed to auto-merge PR to dev. Please merge manually."
                    fi
                else
                    print_warning "Failed to create PR for dev branch"
                fi
            fi
        else
            # Even if no dev PR is needed, we should still create QA branch if it doesn't exist
            if [ "$DETECTED_WORKFLOW_TYPE" = "gke" ] || [ "$DETECTED_WORKFLOW_TYPE" = "cloudrun" ]; then
                print_info "No dev PR needed, but checking if QA branch needs to be created"
                # We're already in clone_dir from line 909, just check if qa branch exists
                if ! git ls-remote --heads origin qa | grep -q qa; then
                    print_info "QA branch doesn't exist, creating it from dev"
                    create_qa_branch "$(pwd)" "$repo_owner" "$repo_name"
                else
                    print_info "QA branch already exists"
                fi
            fi
        fi
        
        # Create PR for main branch if tags were updated
        if [ "$MAIN_TAGS_UPDATED" = "true" ]; then
            print_info "Creating PR for main branch workflow updates"
            git checkout main 2>/dev/null
            
            # Create feature branch for main
            local main_branch_name="feature/update-workflow-tags-main-$(date +%Y%m%d-%H%M%S)"
            print_info "Creating feature branch: $main_branch_name from main"
            git checkout -b "$main_branch_name" 2>/dev/null
            
            # Now actually update the workflow tags
            local workflow_file=".github/workflows/main.yaml"
            [ ! -f "$workflow_file" ] && workflow_file=".github/workflows/main.yml"
            
            if [ -f "$workflow_file" ]; then
                # Update all workflow tags to v1.3.0 (handles both v1.x.0 and v1.x.x patterns)
                sed -i 's/@workflow\/v1\.[0-9]\.[0-9]/@workflow\/v1.3.0/g' "$workflow_file"
                
                # Add qa branch to the branches list if not already present
                if ! grep -q "\- qa" "$workflow_file"; then
                    # Add qa branch after dev in the branches list
                    sed -i '/branches:/,/^[^ ]/ {
                        /- dev$/a\      - qa
                    }' "$workflow_file"
                    print_success "Added qa branch to workflow triggers"
                fi
                
                # For GKE repositories, create helm/values.qa.yaml
                if [ "$DETECTED_WORKFLOW_TYPE" = "gke" ]; then
                    create_helm_values_qa "$workflow_file" "$DETECTED_WORKFLOW_TYPE"
                    # Stage the new helm file if it was created
                    if [ -f "helm/values.qa.yaml" ]; then
                        git add helm/values.qa.yaml
                    fi
                fi
                
                # Add OIDC permissions to build job if not already present
                if ! grep -q "permissions:" "$workflow_file" || ! grep -A2 "build:" "$workflow_file" | grep -q "permissions:"; then
                    # Add permissions after the build job declaration
                    sed -i '/^  build:$/a\    permissions:\n      contents: read\n      id-token: write  # Required for OIDC' "$workflow_file"
                    print_success "Added OIDC permissions to build job"
                fi
                
                # Add OIDC permissions to deploy job if not already present
                if ! grep -A2 "deploy:" "$workflow_file" | grep -q "permissions:"; then
                    # Add permissions after the deploy job declaration
                    sed -i '/^  deploy:$/a\    permissions:\n      contents: read\n      id-token: write  # Required for OIDC' "$workflow_file"
                    print_success "Added OIDC permissions to deploy job"
                fi
                
                # Remove "with" blocks and replace with comments based on workflow type
                if [ "$DETECTED_WORKFLOW_TYPE" = "cloudrun" ]; then
                    # For CloudRun workflows - use awk for reliable processing
                    awk '
                    BEGIN { in_build = 0; in_deploy = 0; in_with = 0; skip_lines = 0 }
                    
                    /^  build:/ { in_build = 1; in_deploy = 0; print; next }
                    /^  deploy:/ { in_build = 0; in_deploy = 1; print; next }
                    /^  [a-z]+:/ && !/^  (build|deploy):/ { in_build = 0; in_deploy = 0; in_with = 0; print; next }
                    
                    /^    with:/ {
                        if (in_build) {
                            print
                            print "      cloudrun: true"
                            print "    # with: # Variables: gcp_repository, gcp_artifact_registry_host, slack_channel"
                            in_with = 1
                            skip_lines = 1
                            next
                        } else if (in_deploy) {
                            print "    # with: # Variables: deploy_name, region, port, memory, cpu, min_instances, slack_channel"
                            in_with = 1
                            skip_lines = 1
                            next
                        }
                    }
                    
                    /^    [a-z]/ && !/^      / {
                        if (skip_lines) {
                            skip_lines = 0
                            in_with = 0
                        }
                    }
                    
                    {
                        if (!skip_lines) print
                        else if (/^      /) next
                        else { skip_lines = 0; in_with = 0; print }
                    }
                    ' "$workflow_file" > "${workflow_file}.tmp" && mv "${workflow_file}.tmp" "$workflow_file"
                    
                    print_success "Preserved cloudrun: true and removed other CloudRun variables"
                    
                elif [ "$DETECTED_WORKFLOW_TYPE" = "gke" ]; then
                    # For GKE workflows
                    # Replace build job's with block
                    sed -i '/^  build:$/,/^  [a-z]/ {
                        /^    with:/,/^    [a-z]/ {
                            /^    with:/c\    # with: # Variables: gcp_repository, gcp_artifact_registry_host, slack_channel
                            /^      /d
                        }
                    }' "$workflow_file"
                    
                    # Replace deploy job's with block
                    sed -i '/^  deploy:$/,/^[a-z]/ {
                        /^    with:/,/^    [a-z]/ {
                            /^    with:/c\    # with: # Variables: namespace, values_file, chart_oci_path, chart_version, gcp_artifact_registry_host, slack_channel
                            /^      /d
                        }
                    }' "$workflow_file"
                    print_success "Replaced 'with' blocks with GKE variable comments"
                fi
                
                print_success "Updated all workflow tags to v1.3.0, added OIDC permissions, and replaced with blocks in $workflow_file"
            fi
            
            # Configure git to use gh for this repository
            git config credential.helper "!gh auth git-credential"
            
            # Stage and commit changes
            git add .github/workflows/
            local main_commit_message="Update workflow to v1.3.0 with OIDC, QA branch, and environment variables on main branch

- Updated workflow tags to @workflow/v1.3.0 (from earlier versions)
- Added qa branch to workflow triggers
- Added OIDC permissions (id-token: write) to build and deploy jobs
- Replaced 'with' blocks with comments listing required environment variables
- GitHub environments are configured with all secrets and variables (dev, qa, main)
- Pipeline is ready to work after merge with OIDC authentication"
            
            # Add note about helm/values.qa.yaml for GKE
            if [ "$DETECTED_WORKFLOW_TYPE" = "gke" ] && [ -f "helm/values.qa.yaml" ]; then
                main_commit_message="$main_commit_message
- Created helm/values.qa.yaml for QA environment"
            fi
            
            if git commit -m "$main_commit_message" 2>/dev/null; then
                print_success "Committed changes on main branch: $main_branch_name"
                
                # Push the branch with authentication
                GIT_TERMINAL_PROMPT=0 git push -u origin "$main_branch_name" 2>/dev/null
                
                # Create PR for main
                local main_pr_title="Update workflow to v1.3.0 with OIDC, QA branch, and environment variables on main branch"
                local main_pr_body="## Changes Made

- ✅ Updated workflow tags to \`@workflow/v1.3.0\` (from earlier versions)
- ✅ Added \`qa\` branch to workflow triggers
- ✅ Added OIDC permissions to build and deploy jobs:
  - \`contents: read\`
  - \`id-token: write\` (Required for OIDC authentication)
- ✅ Replaced 'with' blocks with comments listing required environment variables
  - Variables are now configured in GitHub environments (dev/qa/main)
- ✅ Target branch: \`main\`
- ✅ GitHub environment variables and secrets are already configured for all environments
- ✅ Pipeline will work correctly after merge with OIDC authentication"
                
                # Add note about helm/values.qa.yaml for GKE
                if [ "$DETECTED_WORKFLOW_TYPE" = "gke" ] && [ -f "helm/values.qa.yaml" ]; then
                    main_pr_body="$main_pr_body
- ✅ Created \`helm/values.qa.yaml\` for QA environment"
                fi
                
                main_pr_body="$main_pr_body

## ✅ Safe to Merge
All environment variables and secrets have been configured before creating this PR."
                
                if gh pr create --title "$main_pr_title" --body "$main_pr_body" --base "main" --head "$main_branch_name" 2>/dev/null; then
                    print_success "Pull request created for main branch"
                    
                    # Auto-merge the PR
                    print_info "Auto-merging pull request to main..."
                    if gh pr merge --merge --delete-branch 2>/dev/null; then
                        print_success "Pull request merged to main successfully!"
                    else
                        print_warning "Failed to auto-merge PR to main. Please merge manually."
                    fi
                else
                    print_warning "Failed to create PR for main branch"
                fi
            fi
        fi
        
        # Return to original directory
        cd "$ORIGINAL_DIR"
        
        print_success "All workflow updates and environment configuration completed!"
        
        # Clean up temp files
        rm -f "$EXTRACTED_VARS_FILE"
    else
        print_warning "No workflow variables extracted for $repo_name"
        print_info "Skipping environment setup for this repository"
    fi
    
    # Clean up
    print_info "Cleaning up temporary files for $repo_name"
    rm -rf "$clone_dir"
    
    # Restore original repo_secrets.env if it was updated
    if [ "$is_voice_updated" = "true" ]; then
        restore_repo_secrets
    fi
    
    print_success "Repository $repo_name processing completed!"
    
    # Reset global variables for next repository
    unset DETECTED_WORKFLOW_TYPE
    unset EXTRACTED_VARS_FILE
    unset DEV_TAGS_UPDATED
    unset MAIN_TAGS_UPDATED
    
    return 0
}

# Function to process all repositories in batch mode
process_batch_repositories() {
    local repo_list_file="repolist.txt"
    local repo_owner="$GITHUB_ORG"
    
    if [ ! -f "$repo_list_file" ]; then
        print_error "Repository list file not found: $repo_list_file"
        print_info "Please run the script with --generate-list first"
        return 1
    fi
    
    # Count lines more reliably (handles files without trailing newline)
    local total_repos=$(grep -c . "$repo_list_file" 2>/dev/null || echo 0)
    local current_repo=0
    local successful_repos=0
    local failed_repos=0
    
    print_info "Starting batch processing of $total_repos repositories"
    print_info "========================================="
    
    while IFS= read -r repo_name || [ -n "$repo_name" ]; do
        # Skip empty lines
        [ -z "$repo_name" ] && continue
        
        current_repo=$((current_repo + 1))
        
        print_info "Processing repository $current_repo/$total_repos: $repo_name"
        
        if process_single_repository "$repo_name" "$repo_owner" "true"; then
            successful_repos=$((successful_repos + 1))
            print_success "✅ Successfully processed: $repo_name"
        else
            failed_repos=$((failed_repos + 1))
            print_error "❌ Failed to process: $repo_name"
        fi
        
        print_info "Progress: $current_repo/$total_repos (Success: $successful_repos, Failed: $failed_repos)"
        print_info "========================================="
        
        # Add a small delay between repositories to avoid rate limiting
        sleep 2
        
    done < "$repo_list_file"
    
    print_success "Batch processing completed!"
    print_info "Final Results:"
    print_info "- Total repositories: $total_repos"
    print_info "- Successfully processed: $successful_repos"
    print_info "- Failed: $failed_repos"
    
    return 0
}

# Main function
main() {
    print_info "Starting GitHub Workflow Analysis and Environment Setup"
    print_info "GitHub Organization: $GITHUB_ORG"
    
    # Store original directory
    ORIGINAL_DIR=$(pwd)
    
    # Set environment variables to prevent git prompts
    export GIT_TERMINAL_PROMPT=0
    export GIT_ASKPASS=/bin/echo
    export GH_HOST=github.com
    
    # Check dependencies and authentication first
    check_dependencies
    check_github_auth
    
    # Parse command line arguments
    case "${1:-}" in
        --generate-list)
            print_info "Generating repository list mode"
            generate_repo_list "$GITHUB_ORG"
            exit $?
            ;;
        --batch)
            print_info "Batch processing mode"
            process_batch_repositories
            exit $?
            ;;
        --help|-h)
            print_info "Usage:"
            print_info "  $0                    # Interactive mode - process single repository"
            print_info "  $0 <repo-name>        # Process specific repository"
            print_info "  $0 --generate-list    # Generate repository list for batch processing"
            print_info "  $0 --batch            # Process all repositories from repolist.txt"
            print_info "  $0 --help             # Show this help message"
            exit 0
            ;;
        "")
            # Interactive mode - prompt for repository name
            echo -n "Enter repository name (or 'batch' for batch processing): "
            read repo_input
            if [ -z "$repo_input" ]; then
                print_error "Repository name cannot be empty"
                exit 1
            elif [ "$repo_input" = "batch" ]; then
                process_batch_repositories
                exit $?
            else
                process_single_repository "$repo_input" "$GITHUB_ORG" "false"
                exit $?
            fi
            ;;
        *)
            # Single repository mode
            process_single_repository "$1" "$GITHUB_ORG" "false"
            exit $?
            ;;
    esac
}

# Run main function with all arguments
main "$@"