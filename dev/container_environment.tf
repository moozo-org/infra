# Container Apps environment that will run the API container app.
resource "azurerm_container_app_environment" "dev" {
  name                       = "cae-moozo-dev"
  resource_group_name        = azurerm_resource_group.dev.name
  location                   = "belgiumcentral"
  logs_destination           = "log-analytics"
  log_analytics_workspace_id = azurerm_log_analytics_workspace.dev.id

  # Only the serverless Consumption profile (pay per use), no dedicated profile.
  # Azure adds this profile to every new environment; declaring it keeps plans clean.
  workload_profile {
    name                  = "Consumption"
    workload_profile_type = "Consumption"
  }

  tags = {
    env     = "dev"
    project = "moozo"
    owner   = "mehdi"
    phase   = "v1"
  }
}
