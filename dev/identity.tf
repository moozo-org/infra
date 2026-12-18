# Managed identity of the API container app.
# Created here, before the app, so that its role assignments exist when the app starts.
resource "azurerm_user_assigned_identity" "api" {
  name                = "id-moozo-api-dev"
  resource_group_name = azurerm_resource_group.dev.name
  location            = "belgiumcentral"

  tags = {
    env     = "dev"
    project = "moozo"
    owner   = "mehdi"
    phase   = "v1"
  }
}

# The shared container registry, managed by the shared/ root (read only here).
data "azurerm_container_registry" "shared" {
  name                = "crmoozoshared89vb"
  resource_group_name = "rg-moozo-shared"
}

# Lets the API identity pull images from the shared registry.
resource "azurerm_role_assignment" "api_acr_pull" {
  scope                = data.azurerm_container_registry.shared.id
  role_definition_name = "AcrPull"
  principal_id         = azurerm_user_assigned_identity.api.principal_id
  principal_type       = "ServicePrincipal"
}

# Lets the API identity read secret values from the Key Vault.
resource "azurerm_role_assignment" "api_kv_secrets_user" {
  scope                = azurerm_key_vault.dev.id
  role_definition_name = "Key Vault Secrets User"
  principal_id         = azurerm_user_assigned_identity.api.principal_id
  principal_type       = "ServicePrincipal"
}
