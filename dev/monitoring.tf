# Log Analytics workspace receiving the logs of the Container Apps environment.
# The first 5 GB of ingestion per month are free (per billing account):
# 0.15 GB/day x 31 days = 4.65 GB, so the daily cap keeps the month inside the free allowance.
# The first 31 days of retention are free, so 30 days costs nothing.
resource "azurerm_log_analytics_workspace" "dev" {
  name                = "law-moozo-dev"
  resource_group_name = azurerm_resource_group.dev.name
  location            = "belgiumcentral"
  sku                 = "PerGB2018"
  retention_in_days   = 30
  daily_quota_gb      = 0.15

  tags = {
    env     = "dev"
    project = "moozo"
    owner   = "mehdi"
    phase   = "v1"
  }
}
