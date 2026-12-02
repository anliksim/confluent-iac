# Authentication is taken from the environment (az CLI login, ARM_* env vars,
# managed identity, OIDC, ...). The az CLI must also be logged in: the result
# of the check is read with `az container show` / `az container logs`.
provider "azurerm" {
  features {}
  subscription_id = var.azure_subscription_id
}
