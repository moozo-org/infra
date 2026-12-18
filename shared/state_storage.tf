# Storage account holding the Terraform state of every root (shared, dev).
# The name must be globally unique, hence the "89vb" suffix.
resource "azurerm_storage_account" "state" {
  name                            = "stmoozoshared89vb"
  resource_group_name             = azurerm_resource_group.shared.name
  location                        = "belgiumcentral"
  account_kind                    = "StorageV2"
  account_tier                    = "Standard"
  account_replication_type        = "LRS"
  https_traffic_only_enabled      = true
  min_tls_version                 = "TLS1_2"
  allow_nested_items_to_be_public = false

  # Versioning keeps older copies of each state file, so a broken state can be restored.
  blob_properties {
    versioning_enabled = true
  }

  tags = {
    env     = "shared"
    project = "moozo"
    owner   = "mehdi"
    phase   = "v1"
  }
}

# Private container for the state files (shared.tfstate, dev.tfstate, ...).
resource "azurerm_storage_container" "tfstate" {
  name                  = "tfstate"
  storage_account_id    = azurerm_storage_account.state.id
  container_access_type = "private"
}

# Lets the logged-in user read and write state blobs with Entra ID.
# The Owner role manages the account but does not include blob data access.
resource "azurerm_role_assignment" "state_blob_contributor" {
  scope                = azurerm_storage_account.state.id
  role_definition_name = "Storage Blob Data Contributor"
  principal_id         = data.azurerm_client_config.current.object_id
  principal_type       = "User"
}
