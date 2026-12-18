terraform {
  required_version = "1.17.2"

  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "4.81.0"
    }
    # Only used to read the e-mail address of the logged-in user for the budget alerts.
    azuread = {
      source  = "hashicorp/azuread"
      version = "3.10.0"
    }
    # MongoDB Atlas: project, free cluster, database user and IP access list.
    mongodbatlas = {
      source  = "mongodb/mongodbatlas"
      version = "2.22.0"
    }
    # Only used to generate the password of the MongoDB database user.
    random = {
      source  = "hashicorp/random"
      version = "3.9.1"
    }
  }

  # Remote state in the shared storage account (created by the shared/ root).
  # use_azuread_auth makes Terraform log in with Entra ID, so no storage key is needed.
  backend "azurerm" {
    use_azuread_auth     = true
    storage_account_name = "stmoozoshared89vb"
    container_name       = "tfstate"
    key                  = "dev.tfstate"
  }
}
