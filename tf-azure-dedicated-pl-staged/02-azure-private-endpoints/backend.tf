# Local state is used by default.
#
# For anything beyond a local experiment, store state remotely. Uncomment, adjust,
# run `terraform init -migrate-state`. Also switch the terraform_remote_state data
# source in data.tf to the azurerm backend used by stage 1.
#
# terraform {
#   backend "azurerm" {
#     resource_group_name  = "rg-tfstate"
#     storage_account_name = "sttfstate<unique>"
#     container_name       = "tfstate"
#     key                  = "confluent-pl/02-azure-private-endpoints.tfstate"
#     use_azuread_auth     = true
#   }
# }
