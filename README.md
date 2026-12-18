# infra

Terraform code and scripts that build the Moozo development environment on Azure and MongoDB Atlas.

## What is here

- `shared/`: long-lived resources in `rg-moozo-shared`: the container registry `crmoozoshared89vb` and the storage account `stmoozoshared89vb` that holds the Terraform state of both roots.
- `dev/`: the dev environment in `rg-moozo-dev`: API container app, Key Vault, Log Analytics, storage, Atlas M0 database, budget. The two roots are separate so that `dev/` can be destroyed and rebuilt without losing the images or the state.
- `scripts/deploy-api.sh`: builds the API image from a backend checkout, pushes it, and rolls it out to the container app.
- `scripts/deploy-web.sh`: builds the web front from a frontend-web checkout and uploads it to the static website.
- Terraform describes resources in `*.tf` files; `plan` shows what would change, `apply` makes it, `destroy` deletes everything of a root. Run every command from the root of this repository.

## Prerequisites

- Terraform `1.17.2`, Azure CLI `2.93.0` with the log query extension (`az extension add --name log-analytics`), Docker `29` with buildx, Node `24` with npm `12`, git.
- Log in to Azure (opens a browser) and check the subscription:

```sh
az login
az account show --query name --output tsv   # must print: Azure for Students
```

- Create `$HOME/.config/moozo/secrets.env` from `dev/secrets.env.example` and fill in the Atlas values. Use an organization API key with the Project Creator role.
- Load the file in each new terminal before working in `dev/` or publishing the front.

```sh
set -a
. "$HOME/.config/moozo/secrets.env"
set +a
export MONGODB_ATLAS_PUBLIC_API_KEY="$MONGODB_ATLAS_PUBLIC_KEY"
export MONGODB_ATLAS_PRIVATE_API_KEY="$MONGODB_ATLAS_PRIVATE_KEY"
export TF_VAR_atlas_org_id="$MONGODB_ATLAS_ORG_ID"
```

- To send email with Brevo, fill in its three fields in the same file before running `apply`.

## Deploy from zero

1. `shared/`, only once ever (it stores its own state, so it starts with a local state; see `shared/versions.tf`):
   comment out the `backend` block, run `terraform -chdir=shared init` and `terraform -chdir=shared apply`, uncomment the block,
   run `terraform -chdir=shared init -migrate-state`, check `terraform -chdir=shared state list`, delete `shared/terraform.tfstate*`.
   If `shared/` already exists, only check it (exit code 0 = nothing to change):

```sh
terraform -chdir=shared init
terraform -chdir=shared plan -detailed-exitcode
```

2. Push the first API image before creating the dev resource group: `scripts/deploy-api.sh --push-only <backend checkout>`
3. Create the dev environment (about 10 minutes; type `yes` when asked):

```sh
terraform -chdir=dev init
terraform -chdir=dev apply
```

4. Publish the front (it reads the API address from the Terraform outputs): `scripts/deploy-web.sh <frontend-web checkout>`

## Publish a new version

- API: commit in the backend checkout, then `scripts/deploy-api.sh <backend checkout>`. The image is tagged with the commit hash and `latest`; a new revision starts. Terraform ignores the image, so a later `apply` never resets it.
- Front: commit in the frontend-web checkout, then `scripts/deploy-web.sh <frontend-web checkout>`.

## Read the API logs

The API scales to zero when idle: send it a request first, or there is no replica to read from.

```sh
az containerapp logs show --resource-group rg-moozo-dev --name ca-moozo-api-dev --type console --tail 50
```

Older logs are in Log Analytics (they arrive a few minutes late):

```sh
WORKSPACE=$(az monitor log-analytics workspace show --resource-group rg-moozo-dev --workspace-name law-moozo-dev --query customerId --output tsv)
az monitor log-analytics query --workspace "$WORKSPACE" --timespan PT1H --output table \
  --analytics-query "ContainerAppConsoleLogs_CL | where ContainerAppName_s == 'ca-moozo-api-dev' | order by TimeGenerated desc | project TimeGenerated, Log_s | take 20"
```

## Return to the previous API image

List the image tags, newest first (`latest` always points to the newest push), then run an older tag:

```sh
az acr repository show-tags --name crmoozoshared89vb --repository moozo-api --orderby time_desc --top 5 --output table
az containerapp update --resource-group rg-moozo-dev --name ca-moozo-api-dev --image crmoozoshared89vb.azurecr.io/moozo-api:<tag>
az containerapp revision list --resource-group rg-moozo-dev --name ca-moozo-api-dev --output table
```

## Destroy the dev environment

```sh
terraform -chdir=dev destroy
```

Type `yes` when asked. This deletes the database and the stored photos; the registry, its images and the state stay in `shared/`.

To rebuild, replace the checkout paths below with yours. Publish the front last so it picks up the API address from Terraform.

```sh
terraform -chdir=dev apply
scripts/deploy-api.sh /path/to/backend
scripts/deploy-web.sh /path/to/frontend-web
```

## Addresses and names

- `terraform -chdir=dev output` prints `api_url` (API, `/docs` for its documentation) and `web_url` (front), plus the names below.
- `rg-moozo-shared`: `crmoozoshared89vb` (registry), `stmoozoshared89vb` (state, container `tfstate`).
- `rg-moozo-dev`: `ca-moozo-api-dev` (API), `cae-moozo-dev` (Container Apps environment), `id-moozo-api-dev` (API identity), `kv-moozo-dev-89vb` (Key Vault), `law-moozo-dev` (logs), `stmoozodata89vb` (containers `photos`, `floorplans`), `stmoozoweb89vb` (front).
- Atlas: project `moozo-dev`, M0 cluster `moozo-dev`, database `moozo`, user `moozo-api-dev`. Budget: `budget-moozo-dev`.

## Decisions

- Region `belgiumcentral` for every Azure resource: the subscription policy allows only five European regions, and one Container Apps environment per region.
- Static Web Apps exists in none of them, so the front is a Storage static website; `/`, `/login`, `/register`, `/style` answer 200, deep links (`/event/<id>/...`) load the app with status 404.
- `az acr build` is refused in `belgiumcentral`, so images are built with local Docker buildx for `linux/amd64`.
- Atlas M0 (free) on Azure `EUROPE_WEST`, open to all addresses (Consumption apps have no fixed outbound IP); protection is TLS and a 40-character password of a user limited to `readWrite` on `moozo`.
- The API uses its managed identity to read the MongoDB connection string from Key Vault and pull images from the registry. Terraform also stores the connection string and the optional Brevo key in the remote dev state, which must be treated as sensitive.
- Key Vault purge protection is off, so destroy then apply can reuse the vault name.
- The API runs with `PRODUCTION=false` (keeps `/docs`); CORS on the Container Apps ingress allows the front origin only.
- Images are deployed by `scripts/deploy-api.sh` (later GitHub Actions), not by Terraform.
- A 10 USD monthly budget on the whole subscription e-mails the owner at 50, 80 and 100 %.

## Known debts

- The shared root grants access to the Terraform state through Entra ID to the Azure user who applies it. Teammates and CI need their own role assignments to access the state, manage secrets or publish the front.
- Shared key access stays enabled on the storage accounts.
- The M0 cluster has no backup. Still to come: GitHub Actions with OIDC, Application Insights, alerts, custom domain, production environment.
