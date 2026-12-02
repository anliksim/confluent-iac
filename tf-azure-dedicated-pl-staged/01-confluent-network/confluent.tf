# ---------------------------------------------------------------------------
# Environment (Stream Governance Advanced)
# ---------------------------------------------------------------------------
resource "confluent_environment" "this" {
  count = local.create_environment ? 1 : 0

  display_name = "${local.name_prefix}-env"

  stream_governance {
    package = "ADVANCED"
  }

  # Hard-coded: lifecycle arguments cannot reference variables. To tear down,
  # run `scripts/destroy.sh 01-confluent-network`.
  lifecycle {
    prevent_destroy = true
  }
}

# ---------------------------------------------------------------------------
# Docs step: "Identify a Confluent Cloud network you want to use, or set up a
# new Confluent Cloud network."
# ---------------------------------------------------------------------------
resource "confluent_network" "private_link" {
  count = local.create_network ? 1 : 0

  display_name     = "${local.name_prefix}-azure-privatelink"
  cloud            = "AZURE"
  region           = var.azure_region
  connection_types = ["PRIVATELINK"]

  # PRIVATE: cluster endpoints resolve via private DNS only (recommended by
  # Confluent). Cannot be changed after the network is created.
  dns_config {
    resolution = "PRIVATE"
  }

  environment {
    id = local.environment_id
  }

  lifecycle {
    prevent_destroy = true
  }
}

data "confluent_network" "existing" {
  count = local.create_network ? 0 : 1

  id = var.existing_network_id

  environment {
    id = local.environment_id
  }

  lifecycle {
    postcondition {
      condition     = self.cloud == "AZURE" && contains(self.connection_types, "PRIVATELINK")
      error_message = "existing_network_id must reference an AZURE network with connection type PRIVATELINK."
    }
    postcondition {
      condition     = lower(self.region) == lower(var.azure_region)
      error_message = "existing_network_id is in a different region than var.azure_region."
    }
  }
}

# ---------------------------------------------------------------------------
# Docs step: "Add a Private Link Access in Confluent Cloud."
# Registers the Azure subscription so private endpoint connections from it
# are approved automatically.
# ---------------------------------------------------------------------------
resource "confluent_private_link_access" "azure" {
  display_name = "${local.name_prefix}-azure-pla"

  azure {
    subscription = var.azure_subscription_id
  }

  environment {
    id = local.environment_id
  }

  network {
    id = local.network_id
  }

  lifecycle {
    prevent_destroy = true
  }
}
