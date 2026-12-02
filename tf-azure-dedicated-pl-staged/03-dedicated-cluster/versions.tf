terraform {
  required_version = ">= 1.17"

  required_providers {
    confluent = {
      source  = "confluentinc/confluent"
      version = "~> 2.96"
    }
  }
}
