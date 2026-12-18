# Resource group for long-lived shared resources (state storage, registry).
# Kept apart from rg-moozo-dev so destroying dev never touches them.
resource "azurerm_resource_group" "shared" {
  name     = "rg-moozo-shared"
  location = "belgiumcentral"

  tags = {
    env     = "shared"
    project = "moozo"
    owner   = "mehdi"
    phase   = "v1"
  }
}
