output "resource_group_name" {
  value = azurerm_resource_group.dev.name
}

output "key_vault_name" {
  value = azurerm_key_vault.dev.name
}

output "key_vault_uri" {
  value = azurerm_key_vault.dev.vault_uri
}

output "api_identity_id" {
  value = azurerm_user_assigned_identity.api.id
}

output "api_identity_client_id" {
  value = azurerm_user_assigned_identity.api.client_id
}

output "api_identity_principal_id" {
  value = azurerm_user_assigned_identity.api.principal_id
}

output "container_app_environment_id" {
  value = azurerm_container_app_environment.dev.id
}

output "log_analytics_workspace_id" {
  value = azurerm_log_analytics_workspace.dev.id
}

output "mongodb_cluster_name" {
  value = mongodbatlas_advanced_cluster.dev.name
}

# Host name of the cluster, without the mongodb+srv:// prefix. Not secret.
output "mongodb_srv_host" {
  value = trimprefix(mongodbatlas_advanced_cluster.dev.connection_strings.standard_srv, "mongodb+srv://")
}

# HTTPS address of the web front, without its trailing slash.
output "web_url" {
  value = trimsuffix(azurerm_storage_account.web.primary_web_endpoint, "/")
}

output "data_storage_account_name" {
  value = azurerm_storage_account.data.name
}

output "web_storage_account_name" {
  value = azurerm_storage_account.web.name
}

output "api_app_name" {
  value = azurerm_container_app.api.name
}

# HTTPS address of the API, without a trailing slash.
output "api_url" {
  value = "https://${azurerm_container_app.api.ingress[0].fqdn}"
}
