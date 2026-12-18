output "registry_name" {
  description = "Name of the container registry."
  value       = azurerm_container_registry.main.name
}

output "registry_login_server" {
  description = "Login server of the container registry, used to tag and push images."
  value       = azurerm_container_registry.main.login_server
}

output "registry_id" {
  description = "Resource ID of the container registry, used for role assignments."
  value       = azurerm_container_registry.main.id
}

output "state_storage_account_name" {
  description = "Name of the storage account holding all Terraform state."
  value       = azurerm_storage_account.state.name
}
