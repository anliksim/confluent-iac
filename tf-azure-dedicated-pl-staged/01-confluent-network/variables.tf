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
variable "prefix" {
  description = "Name prefix applied to all resources."
  type        = string
  default     = "cc-poc"

  validation {
    condition     = can(regex("^[a-z][a-z0-9-]{1,20}$", var.prefix))
    error_message = "prefix must be 2-21 chars, lowercase letters, digits and hyphens, starting with a letter."
  }
}

variable "azure_region" {
  description = "Azure region of the Confluent Cloud network. Must match the region of the Hub VNet used in stage 2."
  type        = string
  default     = "westeurope"
}

variable "azure_subscription_id" {
  description = "Azure subscription in which the private endpoints will be created (stage 2). Registered as Private Link Access so endpoint connections are auto-approved."
  type        = string

  validation {
    condition     = can(regex("^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$", var.azure_subscription_id))
    error_message = "azure_subscription_id must be a UUID."
  }
}

# ---------------------------------------------------------------------------
# Optional: reuse an existing environment / network
# ---------------------------------------------------------------------------
variable "existing_environment_id" {
  description = "ID (env-xxxxx) of an existing Confluent Cloud environment to use. Leave null to create a new one."
  type        = string
  default     = null

  validation {
    condition     = var.existing_environment_id == null || can(regex("^env-[a-z0-9]+$", var.existing_environment_id))
    error_message = "existing_environment_id must look like env-xxxxx."
  }
}

variable "existing_network_id" {
  description = "ID (n-xxxxx) of an existing Azure PRIVATELINK Confluent Cloud network to use. Requires existing_environment_id. Leave null to create a new one."
  type        = string
  default     = null

  validation {
    condition     = var.existing_network_id == null || can(regex("^n-[a-z0-9]+$", var.existing_network_id))
    error_message = "existing_network_id must look like n-xxxxx."
  }

  validation {
    condition     = var.existing_network_id == null || var.existing_environment_id != null
    error_message = "existing_network_id requires existing_environment_id to be set."
  }
}
