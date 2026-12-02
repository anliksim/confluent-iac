# Outputs of stage 1 (environment ID, network ID, endpoint suffix).
data "terraform_remote_state" "network" {
  backend = "local"

  config = {
    path = var.network_state_path
  }
}

# Schema Registry is provisioned automatically by the Stream Governance
# package of the environment (stage 1). Read after the cluster exists, as in
# the vnet-peering reference setup.
data "confluent_schema_registry_cluster" "this" {
  environment {
    id = local.environment_id
  }

  depends_on = [confluent_kafka_cluster.dedicated]
}
