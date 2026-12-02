resource "azurerm_resource_group" "this" {
  count = var.create_resource_group ? 1 : 0

  name     = var.resource_group_name
  location = data.azurerm_virtual_network.hub.location
  tags     = local.tags
}

# ---------------------------------------------------------------------------
# Docs step: "Provision Private Link endpoints in Azure."
#
# One endpoint per zonal Private Link service alias. The cluster in stage 3 is
# single-zone, but Confluent Cloud picks the zone, and a recreated cluster may
# land in a different one. Endpoints for all zones keep stage 3 independent.
# ---------------------------------------------------------------------------
resource "azurerm_private_endpoint" "confluent" {
  for_each = local.zones

  name                          = local.private_endpoint_names[each.key]
  location                      = local.location
  resource_group_name           = local.resource_group_name
  subnet_id                     = data.azurerm_subnet.private_endpoints[each.key].id
  custom_network_interface_name = lookup(var.private_endpoint_nic_names, each.key, null)
  tags                          = local.tags

  private_service_connection {
    name                              = local.private_endpoint_names[each.key]
    private_connection_resource_alias = local.service_aliases[each.key]
    is_manual_connection              = var.private_endpoint_is_manual_connection
    request_message                   = var.private_endpoint_is_manual_connection ? var.private_endpoint_request_message : null
  }

  lifecycle {
    precondition {
      condition     = lower(var.azure_subscription_id) == lower(local.network.private_link_access_subscription_id)
      error_message = "azure_subscription_id differs from the subscription registered as Private Link Access in stage 1; the endpoint connection would not be approved."
    }
    precondition {
      condition     = replace(lower(local.location), " ", "") == lower(local.network.azure_region)
      error_message = "The Hub VNet is not in the region of the Confluent Cloud network (stage 1 azure_region)."
    }
  }
}

# ---------------------------------------------------------------------------
# Docs step: "Set up DNS records in Azure."
# ---------------------------------------------------------------------------
resource "azurerm_private_dns_zone" "confluent" {
  name                = local.dns_zone_name
  resource_group_name = local.dns_zone_resource_group_name
  tags                = local.tags

  # The zone may be created in resource_group_name, which this stage can create.
  depends_on = [azurerm_resource_group.this]
}

resource "azurerm_private_dns_zone_virtual_network_link" "hub" {
  name                 = local.vnet_link_name
  private_dns_zone_id  = azurerm_private_dns_zone.confluent.id
  virtual_network_id   = data.azurerm_virtual_network.hub.id
  registration_enabled = false
  tags                 = local.tags
}

resource "azurerm_private_dns_zone_virtual_network_link" "additional" {
  for_each = var.additional_vnet_ids_to_link

  name                 = each.key
  private_dns_zone_id  = azurerm_private_dns_zone.confluent.id
  virtual_network_id   = each.value
  registration_enabled = false
  tags                 = local.tags
}

# Bootstrap record: "*" resolves to the endpoints of all zones.
resource "azurerm_private_dns_a_record" "bootstrap" {
  name                = "*"
  private_dns_zone_id = azurerm_private_dns_zone.confluent.id
  ttl                 = var.dns_record_ttl
  records             = sort([for ep in azurerm_private_endpoint.confluent : ep.private_service_connection[0].private_ip_address])
  tags                = local.tags
}

# Zonal records: "*.az<zone>" resolves to the endpoint of that zone (brokers).
resource "azurerm_private_dns_a_record" "zonal" {
  for_each = local.zones

  name                = "*.az${each.key}"
  private_dns_zone_id = azurerm_private_dns_zone.confluent.id
  ttl                 = var.dns_record_ttl
  records             = [azurerm_private_endpoint.confluent[each.key].private_service_connection[0].private_ip_address]
  tags                = local.tags
}
