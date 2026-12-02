output "kafka_cluster_id" {
  description = "Dedicated Kafka cluster ID."
  value       = confluent_kafka_cluster.dedicated.id
}

output "kafka_cluster_zones" {
  description = "Zone(s) the cluster runs in. For SINGLE_ZONE, only the private endpoint of this zone carries broker traffic."
  value       = confluent_kafka_cluster.dedicated.dedicated[0].zones
}

output "kafka_bootstrap_endpoint" {
  description = "Kafka bootstrap endpoint (reachable through Private Link only)."
  value       = confluent_kafka_cluster.dedicated.bootstrap_endpoint
}

output "kafka_rest_endpoint" {
  description = "Kafka REST endpoint (reachable through Private Link only)."
  value       = confluent_kafka_cluster.dedicated.rest_endpoint
}

output "schema_registry_id" {
  description = "Schema Registry cluster ID."
  value       = data.confluent_schema_registry_cluster.this.id
}

output "schema_registry_private_endpoint" {
  description = "Private Schema Registry endpoint over Private Link."
  value       = local.schema_registry_private_endpoint
}

output "schema_registry_public_endpoint" {
  description = "Public Schema Registry endpoint."
  value       = data.confluent_schema_registry_cluster.this.rest_endpoint
}

output "app_manager_service_account_id" {
  description = "ID of the app-manager service account."
  value       = confluent_service_account.app_manager.id
}

output "kafka_api_key" {
  description = "Kafka API key of the app-manager service account."
  value       = confluent_api_key.app_manager_kafka.id
  sensitive   = true
}

output "kafka_api_secret" {
  description = "Kafka API secret of the app-manager service account."
  value       = confluent_api_key.app_manager_kafka.secret
  sensitive   = true
}

output "schema_registry_api_key" {
  description = "Schema Registry API key of the app-manager service account."
  value       = confluent_api_key.app_manager_sr.id
  sensitive   = true
}

output "schema_registry_api_secret" {
  description = "Schema Registry API secret of the app-manager service account."
  value       = confluent_api_key.app_manager_sr.secret
  sensitive   = true
}
