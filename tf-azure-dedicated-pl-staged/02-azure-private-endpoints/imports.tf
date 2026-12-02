# ---------------------------------------------------------------------------
# Config-driven import of manually created resources.
#
# Set import_existing = true (plus any name overrides in terraform.tfvars) and
# run `terraform plan`: existing resources are imported instead of created.
# Imports that already happened are no-ops, so the flag can stay on.
# See README.md -> "Importing manually created resources".
# ---------------------------------------------------------------------------
locals {
  import_zones    = var.import_existing ? local.zones : toset([])
  import_singular = var.import_existing ? toset(["this"]) : toset([])
}

import {
  for_each = local.import_zones
  to       = azurerm_private_endpoint.confluent[each.key]
  id       = "${local.rg_id}/providers/Microsoft.Network/privateEndpoints/${local.private_endpoint_names[each.key]}"
}

import {
  for_each = local.import_singular
  to       = azurerm_private_dns_zone.confluent
  id       = local.dns_zone_id
}

import {
  for_each = local.import_singular
  to       = azurerm_private_dns_zone_virtual_network_link.hub
  id       = "${local.dns_zone_id}/virtualNetworkLinks/${local.vnet_link_name}"
}

import {
  for_each = local.import_singular
  to       = azurerm_private_dns_a_record.bootstrap
  id       = "${local.dns_zone_id}/A/*"
}

import {
  for_each = local.import_zones
  to       = azurerm_private_dns_a_record.zonal[each.key]
  id       = "${local.dns_zone_id}/A/*.az${each.key}"
}
