# Container registry for the application images, read by the dev root with a data source.
# Basic SKU keeps the cost low; the admin user stays off so access goes through Entra ID roles.
# The name must be globally unique, hence the "89vb" suffix.
resource "azurerm_container_registry" "main" {
  name                = "crmoozoshared89vb"
  resource_group_name = azurerm_resource_group.shared.name
  location            = "belgiumcentral"
  sku                 = "Basic"
  admin_enabled       = false

  tags = {
    env     = "shared"
    project = "moozo"
    owner   = "mehdi"
    phase   = "v1"
  }
}
