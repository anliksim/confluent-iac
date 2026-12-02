locals {
  cluster = data.terraform_remote_state.cluster.outputs

  # [subscription, resource group, vnet, subnet]
  subnet_parts = regex("^/subscriptions/([^/]+)/resourceGroups/([^/]+)/providers/Microsoft.Network/virtualNetworks/([^/]+)/subnets/([^/]+)$", var.subnet_id)

  container_group_name = "aci-${var.prefix}-connectivity-check"

  run_check = "exec bash /check/validate-connectivity.sh \"$BOOTSTRAP\" \"$KAFKA_API_KEY\" \"$KAFKA_API_SECRET\""
  command = var.install_tools ? join(" && ", [
    "apk add --no-cache --quiet bash bind-tools openssl kcat",
    local.run_check,
  ]) : local.run_check

  # Mandatory tags come last so they cannot be overridden via var.tags.
  tags = merge(var.tags, {
    owner       = var.owner
    owner_email = var.owner_email
  })
}
