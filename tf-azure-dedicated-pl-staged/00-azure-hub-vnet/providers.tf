# Authentication is taken from the environment (az CLI login, ARM_* env vars,
# managed identity, OIDC, ...). Use the subscription that stage 1 registers as
# Private Link Access.
provider "azurerm" {
  features {}
  subscription_id = var.azure_subscription_id
}
