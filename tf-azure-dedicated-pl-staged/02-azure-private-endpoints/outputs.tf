output "private_endpoint_ids" {
  description = "Private endpoint IDs, keyed by zone."
  value       = { for z, ep in azurerm_private_endpoint.confluent : z => ep.id }
}

output "private_endpoint_ips" {
  description = "Private endpoint IP addresses, keyed by zone."
  value       = { for z, ep in azurerm_private_endpoint.confluent : z => ep.private_service_connection[0].private_ip_address }
}

output "private_dns_zone_id" {
  description = "ID of the Private DNS zone."
  value       = azurerm_private_dns_zone.confluent.id
}

output "private_dns_zone_name" {
  description = "Name of the Private DNS zone (= Confluent network DNS domain)."
  value       = azurerm_private_dns_zone.confluent.name
}
