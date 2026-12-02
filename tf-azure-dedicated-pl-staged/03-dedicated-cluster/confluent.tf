# ---------------------------------------------------------------------------
# Dedicated Kafka cluster in the Private Link network of stage 1.
# Intentionally without prevent_destroy: this stage is meant to be destroyed
# and recreated freely. Stages 1 and 2 are not affected.
# ---------------------------------------------------------------------------
resource "confluent_kafka_cluster" "dedicated" {
  display_name = "${local.name_prefix}-dedicated"
  availability = var.cluster_availability
  cloud        = "AZURE"
  region       = local.network.azure_region

  dedicated {
    cku = var.cluster_cku
  }

  environment {
    id = local.environment_id
  }

  network {
    id = local.network_id
  }
}

# ---------------------------------------------------------------------------
# Service account, RBAC and API keys
# ---------------------------------------------------------------------------
resource "confluent_service_account" "app_manager" {
  display_name = "${local.name_prefix}-app-manager"
  description  = "Service account to manage topics and schemas on the ${local.name_prefix} dedicated cluster"
}

resource "confluent_role_binding" "app_manager_cluster_admin" {
  principal   = "User:${confluent_service_account.app_manager.id}"
  role_name   = "CloudClusterAdmin"
  crn_pattern = confluent_kafka_cluster.dedicated.rbac_crn
}

resource "confluent_role_binding" "app_manager_sr_subjects" {
  principal   = "User:${confluent_service_account.app_manager.id}"
  role_name   = "ResourceOwner"
  crn_pattern = "${data.confluent_schema_registry_cluster.this.resource_name}/subject=*"
}

resource "confluent_api_key" "app_manager_kafka" {
  display_name = "${local.name_prefix}-app-manager-kafka"
  description  = "Kafka API key owned by the app-manager service account"

  # Terraform runs outside the private network and cannot reach the cluster
  # endpoint, so skip the readiness check.
  disable_wait_for_ready = true

  owner {
    id          = confluent_service_account.app_manager.id
    api_version = confluent_service_account.app_manager.api_version
    kind        = confluent_service_account.app_manager.kind
  }

  managed_resource {
    id          = confluent_kafka_cluster.dedicated.id
    api_version = confluent_kafka_cluster.dedicated.api_version
    kind        = confluent_kafka_cluster.dedicated.kind

    environment {
      id = local.environment_id
    }
  }

  depends_on = [confluent_role_binding.app_manager_cluster_admin]
}

resource "confluent_api_key" "app_manager_sr" {
  display_name = "${local.name_prefix}-app-manager-sr"
  description  = "Schema Registry API key owned by the app-manager service account"

  owner {
    id          = confluent_service_account.app_manager.id
    api_version = confluent_service_account.app_manager.api_version
    kind        = confluent_service_account.app_manager.kind
  }

  managed_resource {
    id          = data.confluent_schema_registry_cluster.this.id
    api_version = data.confluent_schema_registry_cluster.this.api_version
    kind        = data.confluent_schema_registry_cluster.this.kind

    environment {
      id = local.environment_id
    }
  }

  depends_on = [confluent_role_binding.app_manager_sr_subjects]
}
