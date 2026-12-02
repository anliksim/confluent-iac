# Stage 0 (optional): Hub VNet

Creates a minimal Hub VNet for stage 2, for setups that don't have one yet:
- a resource group (`rg-<prefix>-hub`)
- the Hub VNet (`vnet-<prefix>-hub`, default `10.100.0.0/24`)
- a subnet for the private endpoints (`/28`)
- optionally, a subnet for client VMs, e.g. to run `scripts/validate-connectivity.sh`
- optionally (`create_aci_subnet`, on by default), a subnet delegated to Azure Container Instances. Stage 4 uses it to run the connectivity check

**Skip this stage if you already have a Hub VNet.** Stage 2 works with any existing VNet and subnet.

Full instructions: [root README, Step 0](../README.md#step-0-optional-create-a-hub-vnet).

```bash
cp terraform.tfvars.example terraform.tfvars
az login && az account set --subscription <hub-subscription-id>
terraform init && terraform plan -out tfplan && terraform apply tfplan
terraform output -raw stage_02_tfvars   # paste into ../02-azure-private-endpoints/terraform.tfvars
terraform output -raw stage_04_tfvars   # paste into ../04-connectivity-check/terraform.tfvars
```

- Use the same subscription and region as stage 1.
- Choose an address space that doesn't overlap with networks you plan to peer or connect.
- Destroy this stage last, after stage 2. Azure won't delete the VNet while endpoints, VMs or peerings still use it.
