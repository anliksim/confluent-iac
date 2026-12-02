# Local state is used by default.
#
# For anything beyond a local experiment, store state remotely. Uncomment, adjust
# and run `terraform init -migrate-state`.
#
# terraform {
#   backend "azurerm" {
#     resource_group_name  = "rg-tfstate"
#     storage_account_name = "sttfstate<unique>"
#     container_name       = "tfstate"
#     key                  = "confluent-pl/00-azure-hub-vnet.tfstate"
#     use_azuread_auth     = true
#   }
# }
