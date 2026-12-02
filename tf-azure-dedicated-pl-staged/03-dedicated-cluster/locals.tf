locals {
  name_prefix = var.prefix

  network        = data.terraform_remote_state.network.outputs
  environment_id = local.network.environment_id
  network_id     = local.network.network_id

  # Private Schema Registry endpoint over the Private Link connection
  # (format documented on the confluent_network `endpoint_suffix` attribute).
  schema_registry_private_endpoint = "https://${data.confluent_schema_registry_cluster.this.id}${local.network.endpoint_suffix}"
}
