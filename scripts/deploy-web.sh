#!/usr/bin/env bash
# Run from the infra repository root so Terraform can find dev/.
# Usage: scripts/deploy-web.sh <path to a frontend-web checkout>
set -euo pipefail

web_dir="$1"

# Refuse to build uncommitted code, so the published commit matches the published files.
if [ -n "$(git -C "$web_dir" status --porcelain)" ]; then
  echo "ERROR: $web_dir has uncommitted changes; commit or discard them first." >&2
  exit 1
fi

commit="$(git -C "$web_dir" rev-parse --short HEAD)"

api_url="$(terraform -chdir=dev output -raw api_url)"
storage_account="$(terraform -chdir=dev output -raw web_storage_account_name)"
web_url="$(terraform -chdir=dev output -raw web_url)"
container="\$web"
echo "Building frontend-web $commit against $api_url"

# Build a temporary copy to keep node_modules and dist out of the checkout.
build_dir="$(mktemp -d)"
trap 'rm -rf "$build_dir"' EXIT
git -c advice.detachedHead=false clone -q "$web_dir" "$build_dir"

# Vite embeds the API URL in the built files.
export VITE_API_URL="$api_url"

npm --prefix "$build_dir" ci
npm --prefix "$build_dir" run build

# Keep old hashed assets so pages opened before this deployment still work.
az storage blob upload-batch \
  --auth-mode login \
  --account-name "$storage_account" \
  --destination "$container" \
  --source "$build_dir/dist" \
  --overwrite \
  --output none

# Revalidate the HTML so browsers can discover the latest assets.
az storage blob upload --auth-mode login --account-name "$storage_account" --container-name "$container" \
  --name index.html --file "$build_dir/dist/index.html" \
  --content-type text/html --content-cache-control no-cache --overwrite --output none

# Give fixed routes their own copy of index.html so direct visits return 200.
az storage blob upload --auth-mode login --account-name "$storage_account" --container-name "$container" \
  --name login --file "$build_dir/dist/index.html" \
  --content-type text/html --content-cache-control no-cache --overwrite --output none

az storage blob upload --auth-mode login --account-name "$storage_account" --container-name "$container" \
  --name register --file "$build_dir/dist/index.html" \
  --content-type text/html --content-cache-control no-cache --overwrite --output none

az storage blob upload --auth-mode login --account-name "$storage_account" --container-name "$container" \
  --name style --file "$build_dir/dist/index.html" \
  --content-type text/html --content-cache-control no-cache --overwrite --output none

echo "Published frontend-web $commit"
echo "Web URL: $web_url"
