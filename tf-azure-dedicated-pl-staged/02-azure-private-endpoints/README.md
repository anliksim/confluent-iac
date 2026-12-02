# Stage 2: Private endpoints and DNS in the Hub VNet

In the existing Hub VNet, this stage creates or imports:
- one private endpoint per Confluent zone
- the Private DNS zone (`<dns_domain>` from stage 1)
- the `*` and `*.az<zone>` A records
- the VNet link to the hub

Full instructions, including **importing manually created resources** (`import_existing = true`): [root README, Step 2](../README.md#step-2-private-endpoints-and-dns-in-the-hub-vnet).

```bash
cp terraform.tfvars.example terraform.tfvars
az login && az account set --subscription <hub-subscription-id>
terraform init && terraform plan -out tfplan && terraform apply tfplan
```

- The Hub VNet and subnet are read with data sources. This stage never modifies them. No Hub VNet yet? Create one with the optional [stage 0](../00-azure-hub-vnet/).
- `azure_subscription_id` must equal the Private Link Access subscription of stage 1. A precondition checks this.
- When importing, never apply a plan that **replaces** an endpoint. Adjust the variables until the plan shows only imports.
