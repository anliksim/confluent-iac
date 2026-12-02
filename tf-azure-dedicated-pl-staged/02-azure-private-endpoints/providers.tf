# Authentication is taken from the environment (az CLI login, ARM_* env vars,
# managed identity, OIDC, ...). The subscription must be the one registered as
# Private Link Access in stage 1 (checked in main.tf).
provider "azurerm" {
  features {}
  subscription_id = var.azure_subscription_id
}
