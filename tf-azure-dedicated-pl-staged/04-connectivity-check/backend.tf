# Local state is used by default. This stage is short-lived: scripts/run-connectivity-check.sh
# destroys it right after the check, so remote state is rarely needed.
#
# If you enable a remote backend, also switch the terraform_remote_state data
# source in data.tf to the backend used by stage 3. The state contains the Kafka
# API secret while the stage exists.
#
# terraform {
#   backend "azurerm" {
#     resource_group_name  = "rg-tfstate"
#     storage_account_name = "sttfstate<unique>"
#     container_name       = "tfstate"
#     key                  = "confluent-pl/04-connectivity-check.tfstate"
#     use_azuread_auth     = true
#   }
# }
