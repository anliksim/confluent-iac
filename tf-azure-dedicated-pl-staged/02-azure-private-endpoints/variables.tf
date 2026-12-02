# ---------------------------------------------------------------------------
# General
# ---------------------------------------------------------------------------
variable "azure_subscription_id" {
  description = "Azure subscription of the Hub VNet and the private endpoints. Must equal the subscription registered as Private Link Access in stage 1."
  type        = string

  validation {
    condition     = can(regex("^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$", var.azure_subscription_id))
    error_message = "azure_subscription_id must be a UUID."
  }
}

variable "network_state_path" {
  description = "Path to the state file of stage 1 (01-confluent-network)."
  type        = string
  default     = "../01-confluent-network/terraform.tfstate"
}

variable "prefix" {
  description = "Name prefix used for resources that don't have an explicit name override."
  type        = string
  default     = "cc-poc"

  validation {
    condition     = can(regex("^[a-z][a-z0-9-]{1,20}$", var.prefix))
    error_message = "prefix must be 2-21 chars, lowercase letters, digits and hyphens, starting with a letter."
  }
}

variable "owner" {
  description = "Owner of the resources (applied as the 'owner' tag)."
  type        = string

  validation {
    condition     = length(trimspace(var.owner)) > 0
    error_message = "owner must not be empty."
  }
}

variable "owner_email" {
  description = "E-mail address of the owner (applied as the 'owner_email' tag)."
  type        = string

  validation {
    condition     = can(regex("^[^@\\s]+@[^@\\s]+\\.[^@\\s]+$", var.owner_email))
    error_message = "owner_email must be a valid e-mail address."
  }
}

variable "tags" {
  description = "Additional tags. 'owner' and 'owner_email' are always set from their variables."
  type        = map(string)
  default     = {}
}

# ---------------------------------------------------------------------------
# Existing Hub VNet (read only, never managed by this stage)
# ---------------------------------------------------------------------------
variable "hub_vnet_name" {
  description = "Name of the existing Hub VNet."
  type        = string
}

variable "hub_vnet_resource_group_name" {
  description = "Resource group of the existing Hub VNet."
  type        = string
}

variable "subnet_name" {
  description = "Existing subnet in the Hub VNet for the private endpoints (used for every zone not listed in subnet_name_by_zone)."
  type        = string
}

variable "subnet_name_by_zone" {
  description = "Optional per-zone subnet override, e.g. { \"1\" = \"snet-pe-1\" }."
  type        = map(string)
  default     = {}
}

# ---------------------------------------------------------------------------
# Private endpoints and DNS
# ---------------------------------------------------------------------------
variable "resource_group_name" {
  description = "Resource group for the private endpoints (and, by default, the Private DNS zone)."
  type        = string
}

variable "create_resource_group" {
  description = "Create resource_group_name (true) or use an existing one (false)."
  type        = bool
  default     = false
}

variable "dns_zone_resource_group_name" {
  description = "Existing resource group for the Private DNS zone. Defaults to resource_group_name."
  type        = string
  default     = null
}

variable "private_endpoint_names" {
  description = "Optional per-zone private endpoint names, e.g. to match manually created endpoints. Default: pe-<prefix>-confluent-az<zone>."
  type        = map(string)
  default     = {}
}

variable "private_endpoint_nic_names" {
  description = "Optional per-zone custom NIC names. Set when importing endpoints created in the Azure portal (portal default: <endpoint-name>-nic); a mismatch forces replacement."
  type        = map(string)
  default     = {}
}

variable "private_endpoint_is_manual_connection" {
  description = "is_manual_connection of the private service connection. Confluent's examples use true; approval is still automatic thanks to the Private Link Access. Must match imported endpoints (a mismatch forces replacement)."
  type        = bool
  default     = true
}

variable "private_endpoint_request_message" {
  description = "Request message of manual private service connections. Set to null if imported endpoints have none."
  type        = string
  default     = "PL"
  nullable    = true
}

variable "vnet_link_name" {
  description = "Name of the Private DNS zone link to the Hub VNet. Default: <prefix>-hub-link."
  type        = string
  default     = null
}

variable "additional_vnet_ids_to_link" {
  description = "Additional VNets (e.g. spokes not using the hub's DNS) to link to the Private DNS zone, as { link-name = vnet-id }."
  type        = map(string)
  default     = {}
}

variable "dns_record_ttl" {
  description = "TTL (seconds) of the A records."
  type        = number
  default     = 60
}

# ---------------------------------------------------------------------------
# Import of manually created resources (see README)
# ---------------------------------------------------------------------------
variable "import_existing" {
  description = "Import existing private endpoints, Private DNS zone, Hub VNet link and A records into state instead of creating them."
  type        = bool
  default     = false
}
