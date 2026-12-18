# Private storage account for event photos and floor plans.
# Only the API identity can write to it (role below); anonymous access is refused.
resource "azurerm_storage_account" "data" {
  name                            = "stmoozodata89vb"
  resource_group_name             = azurerm_resource_group.dev.name
  location                        = "belgiumcentral"
  account_kind                    = "StorageV2"
  account_tier                    = "Standard"
  account_replication_type        = "LRS"
  https_traffic_only_enabled      = true
  min_tls_version                 = "TLS1_2"
  allow_nested_items_to_be_public = false

  blob_properties {
    # A deleted blob can be restored during 7 days.
    delete_retention_policy {
      days = 7
    }

    # Lets the web front, and only the web front, read and upload blobs from the browser.
    # GET and HEAD read a blob, PUT uploads a block blob (with a SAS given by the API).
    # The browser preflight (OPTIONS) is answered by the service for these methods.
    # content-type and the x-ms-* headers (x-ms-blob-type, x-ms-version, ...) are what an upload sends.
    # etag and the x-ms-* response headers are exposed so the front can read them.
    cors_rule {
      allowed_origins    = [trimsuffix(azurerm_storage_account.web.primary_web_endpoint, "/")]
      allowed_methods    = ["GET", "HEAD", "PUT"]
      allowed_headers    = ["content-type", "x-ms-*"]
      exposed_headers    = ["etag", "x-ms-*"]
      max_age_in_seconds = 3600
    }
  }

  tags = {
    env     = "dev"
    project = "moozo"
    owner   = "mehdi"
    phase   = "v1"
  }
}

# Private container for event photos.
resource "azurerm_storage_container" "photos" {
  name                  = "photos"
  storage_account_id    = azurerm_storage_account.data.id
  container_access_type = "private"
}

# Private container for event floor plans.
resource "azurerm_storage_container" "floorplans" {
  name                  = "floorplans"
  storage_account_id    = azurerm_storage_account.data.id
  container_access_type = "private"
}

# Moves photos and floor plans to the cheaper cool tier 30 days after their last change.
resource "azurerm_storage_management_policy" "data" {
  storage_account_id = azurerm_storage_account.data.id

  rule {
    name    = "cool-after-30-days"
    enabled = true

    filters {
      blob_types   = ["blockBlob"]
      prefix_match = ["photos/", "floorplans/"]
    }

    actions {
      base_blob {
        tier_to_cool_after_days_since_modification_greater_than = 30
      }
    }
  }
}

# Lets the API identity read, write and delete blobs in this account.
resource "azurerm_role_assignment" "api_data_blob_contributor" {
  scope                = azurerm_storage_account.data.id
  role_definition_name = "Storage Blob Data Contributor"
  principal_id         = azurerm_user_assigned_identity.api.principal_id
  principal_type       = "ServicePrincipal"
}
