# Local state is used by default; stages 2 and 3 read it via terraform_remote_state
# (see their `network_state_path` variable).
#
# For anything beyond a local experiment, store state remotely. Uncomment, adjust,
# run `terraform init -migrate-state`, and switch the terraform_remote_state data
# sources in stages 2 and 3 to the same azurerm backend.
#
# terraform {
#   backend "azurerm" {
#     resource_group_name  = "rg-tfstate"
#     storage_account_name = "sttfstate<unique>"
#     container_name       = "tfstate"
#     key                  = "confluent-pl/01-confluent-network.tfstate"
#     use_azuread_auth     = true
#   }
# }
