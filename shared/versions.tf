# Bootstrap order (this root stores its own state in the storage account it creates):
#   1. Comment out the backend block, then run `terraform init` and `terraform apply` (local state).
#   2. Uncomment the backend block, then run `terraform init -migrate-state`.
#   3. Once `terraform state list` works from the backend, delete the local terraform.tfstate* files.

terraform {
  required_version = "1.17.2"

  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "4.81.0"
    }
  }

  # Remote state in the storage account of state_storage.tf, locked with a blob lease.
  # use_azuread_auth makes Terraform log in with Entra ID, so no storage key is needed.
  backend "azurerm" {
    use_azuread_auth     = true
    storage_account_name = "stmoozoshared89vb"
    container_name       = "tfstate"
    key                  = "shared.tfstate"
  }
}
