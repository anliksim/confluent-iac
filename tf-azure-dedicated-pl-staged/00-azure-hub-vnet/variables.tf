# ---------------------------------------------------------------------------
# General
# ---------------------------------------------------------------------------
variable "azure_subscription_id" {
  description = "Azure subscription for the Hub VNet. Use the subscription that stage 1 registers as Private Link Access."
  type        = string

  validation {
    condition     = can(regex("^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$", var.azure_subscription_id))
    error_message = "azure_subscription_id must be a UUID."
  }
}

variable "azure_region" {
  description = "Azure region of the Hub VNet. Must match azure_region of stage 1."
  type        = string
  default     = "westeurope"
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
# Hub VNet
# ---------------------------------------------------------------------------
variable "resource_group_name" {
  description = "Resource group created for the Hub VNet. Default: rg-<prefix>-hub."
  type        = string
  default     = null
}

variable "vnet_name" {
  description = "Name of the Hub VNet. Default: vnet-<prefix>-hub."
  type        = string
  default     = null
}

variable "address_space" {
  description = "Address space of the Hub VNet. Must not overlap with networks you peer or connect to it."
  type        = list(string)
  default     = ["10.100.0.0/24"]

  validation {
    condition     = length(var.address_space) > 0 && alltrue([for c in var.address_space : can(cidrhost(c, 0))])
    error_message = "address_space must contain at least one valid CIDR block."
  }
}

variable "private_endpoint_subnet_name" {
  description = "Name of the subnet for the private endpoints."
  type        = string
  default     = "snet-private-endpoints"
}

variable "private_endpoint_subnet_prefix" {
  description = "CIDR of the private endpoint subnet. A /28 is enough for the three endpoints."
  type        = string
  default     = "10.100.0.0/28"

  validation {
    condition     = can(cidrhost(var.private_endpoint_subnet_prefix, 0))
    error_message = "private_endpoint_subnet_prefix must be a valid CIDR block."
  }
}

variable "private_endpoint_network_policies" {
  description = "Network policies for private endpoints in the subnet: Disabled (Azure default), Enabled, NetworkSecurityGroupEnabled or RouteTableEnabled."
  type        = string
  default     = "Disabled"

  validation {
    condition     = contains(["Disabled", "Enabled", "NetworkSecurityGroupEnabled", "RouteTableEnabled"], var.private_endpoint_network_policies)
    error_message = "private_endpoint_network_policies must be Disabled, Enabled, NetworkSecurityGroupEnabled or RouteTableEnabled."
  }
}

variable "create_client_subnet" {
  description = "Create a subnet for client VMs, e.g. to run scripts/validate-connectivity.sh."
  type        = bool
  default     = true
}

variable "client_subnet_name" {
  description = "Name of the client subnet."
  type        = string
  default     = "snet-clients"
}

variable "client_subnet_prefix" {
  description = "CIDR of the client subnet."
  type        = string
  default     = "10.100.0.64/26"

  validation {
    condition     = can(cidrhost(var.client_subnet_prefix, 0))
    error_message = "client_subnet_prefix must be a valid CIDR block."
  }
}

variable "create_aci_subnet" {
  description = "Create a subnet delegated to Azure Container Instances, used by stage 4 (04-connectivity-check) to run the connectivity check inside the Hub VNet."
  type        = bool
  default     = true
}

variable "aci_subnet_name" {
  description = "Name of the Azure Container Instances subnet."
  type        = string
  default     = "snet-aci"
}

variable "aci_subnet_prefix" {
  description = "CIDR of the Azure Container Instances subnet. A /28 is enough for the connectivity check."
  type        = string
  default     = "10.100.0.16/28"

  validation {
    condition     = can(cidrhost(var.aci_subnet_prefix, 0))
    error_message = "aci_subnet_prefix must be a valid CIDR block."
  }
}
