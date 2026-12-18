# Resource group holding every resource of the dev environment.
resource "azurerm_resource_group" "dev" {
  name     = "rg-moozo-dev"
  location = "belgiumcentral"

  tags = {
    env     = "dev"
    project = "moozo"
    owner   = "mehdi"
    phase   = "v1"
  }
}
