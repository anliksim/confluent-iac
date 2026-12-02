output "container_group_name" {
  description = "Name of the container group that ran the check."
  value       = azurerm_container_group.check.name
}

output "logs_command" {
  description = "Command to show the output of the check again."
  value       = "az container logs --subscription ${var.azure_subscription_id} --resource-group ${var.resource_group_name} --name ${azurerm_container_group.check.name}"
}
