terraform {
  # >= 1.7 is required for for_each in import blocks (imports.tf).
  required_version = ">= 1.17"

  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 5.15"
    }
  }
}
