# ---------------------------------------------------------------------------
# One-off connectivity check from inside the Hub VNet.
#
# A container group runs scripts/validate-connectivity.sh once
# (restart_policy = "Never") in a subnet delegated to Azure Container
# Instances. It uses the VNet's DNS and routing like any other client.
#
# Run it with scripts/run-connectivity-check.sh, which applies this stage,
# prints the result and destroys the stage again.
# ---------------------------------------------------------------------------
resource "azurerm_container_group" "check" {
  name                = local.container_group_name
  location            = data.azurerm_virtual_network.this.location
  resource_group_name = var.resource_group_name
  os_type             = "Linux"
  restart_policy      = "Never"
  ip_address_type     = "Private"
  subnet_ids          = [var.subnet_id]
  tags                = local.tags

  container {
    name     = "check"
    image    = var.image
    cpu      = 0.5
    memory   = 0.5
    commands = ["/bin/sh", "-c", local.command]

    # A private IP address requires at least one port. Nothing listens on it.
    ports {
      port     = 8080
      protocol = "TCP"
    }

    environment_variables = {
      BOOTSTRAP = local.cluster.kafka_bootstrap_endpoint
    }

    secure_environment_variables = {
      KAFKA_API_KEY    = local.cluster.kafka_api_key
      KAFKA_API_SECRET = local.cluster.kafka_api_secret
    }

    # The script is mounted from the repository, so there is no copy to keep in sync.
    volume {
      name       = "check"
      mount_path = "/check"
      read_only  = true
      secret = {
        "validate-connectivity.sh" = filebase64("${path.module}/../scripts/validate-connectivity.sh")
      }
    }
  }
}

# Waits until the container has finished, prints its logs and fails the apply
# if any check failed. Replaced whenever the container group is recreated.
resource "terraform_data" "result" {
  triggers_replace = [azurerm_container_group.check.id]

  provisioner "local-exec" {
    command = "${path.module}/wait-for-result.sh"

    environment = {
      AZ_SUBSCRIPTION = var.azure_subscription_id
      RESOURCE_GROUP  = var.resource_group_name
      CONTAINER_GROUP = azurerm_container_group.check.name
      TIMEOUT_SECONDS = var.timeout_seconds
    }
  }
}
