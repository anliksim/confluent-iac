# Stage 1: Confluent Cloud network and Private Link Access

Creates the Confluent Cloud environment (Stream Governance ADVANCED), an Azure **PRIVATELINK** network with private DNS resolution, and a **Private Link Access** for the hub subscription.

Full instructions: [root README, Step 1](../README.md#step-1-confluent-cloud-network-and-private-link-access).

```bash
cp terraform.tfvars.example terraform.tfvars
terraform init && terraform plan -out tfplan && terraform apply tfplan
```

- Outputs are consumed by stages 2 and 3 through `terraform_remote_state`.
- All resources have `prevent_destroy = true`. Destroy with `../scripts/destroy.sh 01-confluent-network`, and only after stages 3 and 2.
- If the network already has a Private Link Access for the subscription, import it first: `terraform import confluent_private_link_access.azure <env-id>/<pla-id>`.
