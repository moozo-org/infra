# Storage account whose static website serves the web front over HTTPS.
# The static website endpoint is always public; allow_nested_items_to_be_public only
# blocks anonymous access through the blob endpoint.
resource "azurerm_storage_account" "web" {
  name                            = "stmoozoweb89vb"
  resource_group_name             = azurerm_resource_group.dev.name
  location                        = "belgiumcentral"
  account_kind                    = "StorageV2"
  account_tier                    = "Standard"
  account_replication_type        = "LRS"
  https_traffic_only_enabled      = true
  min_tls_version                 = "TLS1_2"
  allow_nested_items_to_be_public = false

  tags = {
    env     = "dev"
    project = "moozo"
    owner   = "mehdi"
    phase   = "v1"
  }
}

# Static website hosting; it creates the $web container the front is uploaded to.
# index.html is also the 404 document, so deep links such as /event/<id>/photos
# still load the single-page application, whose router then shows the right page.
resource "azurerm_storage_account_static_website" "web" {
  storage_account_id = azurerm_storage_account.web.id
  index_document     = "index.html"
  error_404_document = "index.html"
}

# Lets the logged-in user upload the front with "az storage blob upload --auth-mode login",
# without any storage key.
resource "azurerm_role_assignment" "me_web_blob_contributor" {
  scope                = azurerm_storage_account.web.id
  role_definition_name = "Storage Blob Data Contributor"
  principal_id         = data.azurerm_client_config.current.object_id
  principal_type       = "User"
}
