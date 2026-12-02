# ---------------------------------------------------------------------------
# General
# ---------------------------------------------------------------------------
variable "azure_subscription_id" {
  description = "Azure subscription of the Hub VNet."
  type        = string

  validation {
    condition     = can(regex("^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$", var.azure_subscription_id))
    error_message = "azure_subscription_id must be a UUID."
  }
}

variable "cluster_state_path" {
  description = "Path to the state file of stage 3 (03-dedicated-cluster)."
  type        = string
  default     = "../03-dedicated-cluster/terraform.tfstate"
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
# Container
# ---------------------------------------------------------------------------
variable "resource_group_name" {
  description = "Existing resource group for the container group."
  type        = string
}

variable "subnet_id" {
  description = "Resource ID of an existing subnet delegated to Microsoft.ContainerInstance/containerGroups, in the Hub VNet or in a spoke that resolves DNS through the hub. Stage 0 creates one (create_aci_subnet)."
  type        = string

  validation {
    condition     = can(regex("^/subscriptions/[^/]+/resourceGroups/[^/]+/providers/Microsoft.Network/virtualNetworks/[^/]+/subnets/[^/]+$", var.subnet_id))
    error_message = "subnet_id must be a subnet resource ID (/subscriptions/.../virtualNetworks/<vnet>/subnets/<subnet>)."
  }
}

variable "image" {
  description = "Container image. The default is Alpine from Amazon ECR Public (a mirror of the official Docker images, which avoids Docker Hub rate limits). It installs bash, dig, openssl and kcat at startup, which needs outbound internet access. For locked-down networks, use an image that already contains them and set install_tools = false."
  type        = string
  default     = "public.ecr.aws/docker/library/alpine:3.22"
}

variable "install_tools" {
  description = "Install the tools with apk at container start (Alpine-based images only)."
  type        = bool
  default     = true
}

variable "timeout_seconds" {
  description = "Maximum time to wait for the check to finish."
  type        = number
  default     = 600

  validation {
    condition     = var.timeout_seconds >= 60
    error_message = "timeout_seconds must be at least 60."
  }
}
