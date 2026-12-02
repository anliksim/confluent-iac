locals {
  resource_group_name = coalesce(var.resource_group_name, "rg-${var.prefix}-hub")
  vnet_name           = coalesce(var.vnet_name, "vnet-${var.prefix}-hub")

  # Mandatory tags come last so they cannot be overridden via var.tags.
  tags = merge(var.tags, {
    owner       = var.owner
    owner_email = var.owner_email
  })
}
