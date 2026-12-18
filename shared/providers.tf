# Azure provider, using the Azure CLI login on the "Azure for Students" subscription.
provider "azurerm" {
  features {}
  subscription_id = "b577e22d-89a6-40cb-80e0-3c0864ff550c"
}

# The identity running Terraform, used to grant it access to the state blobs.
data "azurerm_client_config" "current" {}
