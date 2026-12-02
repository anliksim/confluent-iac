output "environment_id" {
  description = "Confluent Cloud environment ID."
  value       = local.environment_id
}

output "network_id" {
  description = "Confluent Cloud network ID."
  value       = local.network_id
}

output "azure_region" {
  description = "Azure region of the Confluent Cloud network."
  value       = var.azure_region
}

output "dns_domain" {
  description = "DNS domain of the network. Name of the Azure Private DNS zone created in stage 2."
  value       = local.dns_domain
}

output "zonal_subdomains" {
  description = "Zonal DNS subdomains of the network, keyed by zone."
  value       = local.zonal_subdomains
}

output "endpoint_suffix" {
  description = "Endpoint suffix of the network (used e.g. for the private Schema Registry endpoint)."
  value       = local.endpoint_suffix
}

output "private_link_service_aliases" {
  description = "Azure Private Link service aliases, keyed by zone. One private endpoint per alias is created in stage 2."
  value       = local.private_link_service_aliases
}

output "private_link_access_id" {
  description = "Confluent Cloud Private Link Access ID."
  value       = confluent_private_link_access.azure.id
}

output "private_link_access_subscription_id" {
  description = "Azure subscription registered for Private Link Access. Stage 2 must create the private endpoints in this subscription."
  value       = var.azure_subscription_id
}
