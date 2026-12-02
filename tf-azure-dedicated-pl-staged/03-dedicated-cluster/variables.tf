# ---------------------------------------------------------------------------
# Credentials
# ---------------------------------------------------------------------------
variable "confluent_cloud_api_key" {
  description = "Confluent Cloud API key (OrganizationAdmin). Leave null to use the CONFLUENT_CLOUD_API_KEY env var."
  type        = string
  default     = null
  sensitive   = true
}

variable "confluent_cloud_api_secret" {
  description = "Confluent Cloud API secret. Leave null to use the CONFLUENT_CLOUD_API_SECRET env var."
  type        = string
  default     = null
  sensitive   = true
}

# ---------------------------------------------------------------------------
# General
# ---------------------------------------------------------------------------
variable "network_state_path" {
  description = "Path to the state file of stage 1 (01-confluent-network)."
  type        = string
  default     = "../01-confluent-network/terraform.tfstate"
}

variable "prefix" {
  description = "Name prefix applied to all resources."
  type        = string
  default     = "cc-poc"

  validation {
    condition     = can(regex("^[a-z][a-z0-9-]{1,20}$", var.prefix))
    error_message = "prefix must be 2-21 chars, lowercase letters, digits and hyphens, starting with a letter."
  }
}

# ---------------------------------------------------------------------------
# Dedicated cluster
# ---------------------------------------------------------------------------
variable "cluster_availability" {
  description = "Availability of the Dedicated cluster: SINGLE_ZONE or MULTI_ZONE."
  type        = string
  default     = "SINGLE_ZONE"

  validation {
    condition     = contains(["SINGLE_ZONE", "MULTI_ZONE"], var.cluster_availability)
    error_message = "cluster_availability must be SINGLE_ZONE or MULTI_ZONE."
  }
}

variable "cluster_cku" {
  description = "Number of CKUs for the Dedicated cluster (MULTI_ZONE requires at least 2)."
  type        = number
  default     = 1

  validation {
    condition     = var.cluster_cku >= 1 && floor(var.cluster_cku) == var.cluster_cku
    error_message = "cluster_cku must be a whole number >= 1."
  }

  validation {
    condition     = var.cluster_availability != "MULTI_ZONE" || var.cluster_cku >= 2
    error_message = "MULTI_ZONE Dedicated clusters require cluster_cku >= 2."
  }
}
