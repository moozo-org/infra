# Key Vault holding the secrets of the dev environment.
# The name must be globally unique, hence the "89vb" suffix.
# RBAC authorization: access is given with Azure roles, not with access policies.
# Purge protection off and 7 days of soft delete, so that destroy then apply can reuse the name.
resource "azurerm_key_vault" "dev" {
  name                       = "kv-moozo-dev-89vb"
  resource_group_name        = azurerm_resource_group.dev.name
  location                   = "belgiumcentral"
  tenant_id                  = data.azurerm_client_config.current.tenant_id
  sku_name                   = "standard"
  rbac_authorization_enabled = true
  purge_protection_enabled   = false
  soft_delete_retention_days = 7

  tags = {
    env     = "dev"
    project = "moozo"
    owner   = "mehdi"
    phase   = "v1"
  }
}

# Lets the logged-in user (who runs Terraform) create and update secrets in the vault.
resource "azurerm_role_assignment" "kv_secrets_officer_user" {
  scope                = azurerm_key_vault.dev.id
  role_definition_name = "Key Vault Secrets Officer"
  principal_id         = data.azurerm_client_config.current.object_id
  principal_type       = "User"
}
