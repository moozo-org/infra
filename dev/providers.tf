# Load the local settings as shown in the README before running Terraform in dev/.

# Azure provider, using the Azure CLI login on the "Azure for Students" subscription.
provider "azurerm" {
  subscription_id = "b577e22d-89a6-40cb-80e0-3c0864ff550c"

  features {
    # Destroy purges the soft-deleted vault and apply recovers a soft-deleted one,
    # so that destroy then apply can recreate the vault with the same name.
    key_vault {
      purge_soft_delete_on_destroy    = true
      recover_soft_deleted_key_vaults = true
    }
  }
}

# Entra ID provider, using the same Azure CLI login.
provider "azuread" {}

# MongoDB Atlas provider. It reads the organization API key from the
# MONGODB_ATLAS_PUBLIC_API_KEY and MONGODB_ATLAS_PRIVATE_API_KEY environment variables.
provider "mongodbatlas" {}

# The identity running Terraform (tenant id and object id of the logged-in user).
data "azurerm_client_config" "current" {}
