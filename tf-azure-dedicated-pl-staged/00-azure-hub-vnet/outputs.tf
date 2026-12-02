output "resource_group_name" {
  description = "Resource group of the Hub VNet."
  value       = azurerm_resource_group.hub.name
}

output "hub_vnet_name" {
  description = "Name of the Hub VNet."
  value       = azurerm_virtual_network.hub.name
}

output "hub_vnet_id" {
  description = "Resource ID of the Hub VNet."
  value       = azurerm_virtual_network.hub.id
}

output "private_endpoint_subnet_name" {
  description = "Name of the private endpoint subnet."
  value       = azurerm_subnet.private_endpoints.name
}

output "client_subnet_id" {
  description = "Resource ID of the client subnet (null if not created)."
  value       = one(azurerm_subnet.clients[*].id)
}

output "aci_subnet_id" {
  description = "Resource ID of the Azure Container Instances subnet (null if not created)."
  value       = one(azurerm_subnet.aci[*].id)
}

output "stage_02_tfvars" {
  description = "Values to paste into 02-azure-private-endpoints/terraform.tfvars."
  value       = <<-EOT
    azure_subscription_id        = "${var.azure_subscription_id}"
    hub_vnet_name                = "${azurerm_virtual_network.hub.name}"
    hub_vnet_resource_group_name = "${azurerm_resource_group.hub.name}"
    subnet_name                  = "${azurerm_subnet.private_endpoints.name}"
    resource_group_name          = "${azurerm_resource_group.hub.name}"
    create_resource_group        = false
  EOT
}

output "stage_04_tfvars" {
  description = "Values to paste into 04-connectivity-check/terraform.tfvars (null if the ACI subnet is not created)."
  value = var.create_aci_subnet ? join("\n", [
    "azure_subscription_id = \"${var.azure_subscription_id}\"",
    "resource_group_name   = \"${azurerm_resource_group.hub.name}\"",
    "subnet_id             = \"${azurerm_subnet.aci[0].id}\"",
    "",
  ]) : null
}
