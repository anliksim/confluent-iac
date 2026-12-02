locals {
  name_prefix = var.prefix

  create_environment = var.existing_environment_id == null
  create_network     = var.existing_network_id == null

  environment_id = local.create_environment ? confluent_environment.this[0].id : var.existing_environment_id

  # The managed resource and the data source have different object types, so
  # select attribute by attribute rather than the whole object.
  network_id                   = local.create_network ? confluent_network.private_link[0].id : data.confluent_network.existing[0].id
  dns_domain                   = local.create_network ? confluent_network.private_link[0].dns_domain : data.confluent_network.existing[0].dns_domain
  zonal_subdomains             = local.create_network ? confluent_network.private_link[0].zonal_subdomains : data.confluent_network.existing[0].zonal_subdomains
  endpoint_suffix              = local.create_network ? confluent_network.private_link[0].endpoint_suffix : data.confluent_network.existing[0].endpoint_suffix
  private_link_service_aliases = local.create_network ? confluent_network.private_link[0].azure[0].private_link_service_aliases : data.confluent_network.existing[0].azure[0].private_link_service_aliases
}
