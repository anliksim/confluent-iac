# Outputs of stage 3 (bootstrap endpoint, Kafka API key).
data "terraform_remote_state" "cluster" {
  backend = "local"

  config = {
    path = var.cluster_state_path
  }
}

# The container group must be in the region of the VNet of its subnet.
data "azurerm_virtual_network" "this" {
  name                = local.subnet_parts[2]
  resource_group_name = local.subnet_parts[1]
}
