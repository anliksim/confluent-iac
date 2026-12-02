locals {
  network = data.terraform_remote_state.network.outputs

  # Zone => Private Link service alias, e.g. { "1" = "s-abc...privatelink.westeurope.azure.privatelinkservice", ... }
  service_aliases = local.network.private_link_service_aliases
  zones           = toset(keys(local.service_aliases))

  subnet_name_by_zone = { for z in local.zones : z => lookup(var.subnet_name_by_zone, z, var.subnet_name) }

  private_endpoint_names = { for z in local.zones : z => lookup(var.private_endpoint_names, z, "pe-${var.prefix}-confluent-az${z}") }

  resource_group_name          = var.create_resource_group ? azurerm_resource_group.this[0].name : data.azurerm_resource_group.existing[0].name
  location                     = data.azurerm_virtual_network.hub.location
  dns_zone_name                = local.network.dns_domain
  dns_zone_resource_group_name = coalesce(var.dns_zone_resource_group_name, var.resource_group_name)
  vnet_link_name               = coalesce(var.vnet_link_name, "${var.prefix}-hub-link")

  # Mandatory tags come last so they cannot be overridden via var.tags.
  tags = merge(var.tags, {
    owner       = var.owner
    owner_email = var.owner_email
  })

  # Resource ID prefixes for import blocks. Built from variables only, so they
  # are known at plan time.
  rg_id       = "/subscriptions/${var.azure_subscription_id}/resourceGroups/${var.resource_group_name}"
  dns_zone_id = "/subscriptions/${var.azure_subscription_id}/resourceGroups/${local.dns_zone_resource_group_name}/providers/Microsoft.Network/privateDnsZones/${local.dns_zone_name}"
}
