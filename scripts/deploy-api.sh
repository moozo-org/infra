#!/usr/bin/env bash
# Builds the API image and deploys it to the dev container app.
set -euo pipefail

push_only=false
if [[ ${1:-} == --push-only ]]; then
  push_only=true
  shift
fi
if [[ $# -ne 1 ]]; then
  echo "Usage: $0 [--push-only] <path to a backend checkout>" >&2
  exit 2
fi
backend_dir="$1"

registry="crmoozoshared89vb"
login_server="crmoozoshared89vb.azurecr.io"
repository="moozo-api"
app_resource_group="rg-moozo-dev"
app_name="ca-moozo-api-dev"

# Refuse to build uncommitted code, so the tag always matches the code in the image.
if [ -n "$(git -C "$backend_dir" status --porcelain)" ]; then
  echo "ERROR: $backend_dir has uncommitted changes; commit or discard them first." >&2
  exit 1
fi

tag="$(git -C "$backend_dir" rev-parse --short HEAD)"
image="$login_server/$repository:$tag"
echo "Building $image"

az acr login --name "$registry"

# ACR Tasks is unavailable in Belgium Central, so build locally.
# Disable provenance to publish a single-platform manifest without attestations.
docker buildx build \
  --platform linux/amd64 \
  --provenance=false \
  --file "$backend_dir/cmd/Dockerfile" \
  --tag "$image" \
  --tag "$login_server/$repository:latest" \
  --push \
  "$backend_dir"

echo "Pushed $image"

# The first image is needed before Terraform creates the dev resource group.
if [[ "$push_only" == true ]]; then
  exit 0
fi

if app_error="$(az containerapp show --resource-group "$app_resource_group" --name "$app_name" --only-show-errors --output none 2>&1)"; then
  az containerapp update --resource-group "$app_resource_group" --name "$app_name" --image "$image" --output none
  # The old revision keeps traffic until the new one is ready.
  az containerapp revision list --resource-group "$app_resource_group" --name "$app_name" \
    --query "[?properties.trafficWeight > \`0\`].{revision:name, traffic:properties.trafficWeight, image:properties.template.containers[0].image, running:properties.runningState}" \
    --output table
elif [[ "$app_error" == "ERROR: (ResourceNotFound) "* ]]; then
  echo "Container app $app_name does not exist yet. Run 'terraform -chdir=dev apply' to create it with $login_server/$repository:latest."
else
  printf '%s\n' "$app_error" >&2
  exit 1
fi
