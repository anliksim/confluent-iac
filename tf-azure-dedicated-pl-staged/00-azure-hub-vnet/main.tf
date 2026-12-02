# ---------------------------------------------------------------------------
# Optional stage: a minimal Hub VNet for stage 2, for setups that don't have
# one yet. Skip this stage if you already have a Hub VNet and subnet.
# ---------------------------------------------------------------------------
resource "azurerm_resource_group" "hub" {
  name     = local.resource_group_name
  location = var.azure_region
  tags     = local.tags
}

resource "azurerm_virtual_network" "hub" {
  name                = local.vnet_name
  location            = azurerm_resource_group.hub.location
  resource_group_name = azurerm_resource_group.hub.name
  address_space       = var.address_space
  tags                = local.tags
}

# Subnet for the three Confluent private endpoints (stage 2).
resource "azurerm_subnet" "private_endpoints" {
  name                              = var.private_endpoint_subnet_name
  resource_group_name               = azurerm_resource_group.hub.name
  virtual_network_name              = azurerm_virtual_network.hub.name
  address_prefixes                  = [var.private_endpoint_subnet_prefix]
  private_endpoint_network_policies = var.private_endpoint_network_policies
}

# Optional subnet for client VMs (connectivity tests, producers, consumers).
resource "azurerm_subnet" "clients" {
  count = var.create_client_subnet ? 1 : 0

  name                 = var.client_subnet_name
  resource_group_name  = azurerm_resource_group.hub.name
  virtual_network_name = azurerm_virtual_network.hub.name
  address_prefixes     = [var.client_subnet_prefix]
}

# Optional subnet for Azure Container Instances. Stage 4 (04-connectivity-check)
# runs scripts/validate-connectivity.sh in a short-lived container here. ACI
# needs a dedicated subnet delegated to Microsoft.ContainerInstance.
resource "azurerm_subnet" "aci" {
  count = var.create_aci_subnet ? 1 : 0

  name                 = var.aci_subnet_name
  resource_group_name  = azurerm_resource_group.hub.name
  virtual_network_name = azurerm_virtual_network.hub.name
  address_prefixes     = [var.aci_subnet_prefix]

  delegation {
    name = "aci"

    service_delegation {
      name    = "Microsoft.ContainerInstance/containerGroups"
      actions = ["Microsoft.Network/virtualNetworks/subnets/action"]
    }
  }
}
