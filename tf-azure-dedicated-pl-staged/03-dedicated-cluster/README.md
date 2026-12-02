# Stage 3: Dedicated cluster

Creates in the Private Link network of stage 1:
- a Dedicated cluster (default SINGLE_ZONE, 1 CKU)
- an `app-manager` service account with role bindings
- Kafka and Schema Registry API keys

Full instructions: [root README, Step 3](../README.md#step-3-create-the-dedicated-cluster) and [Step 4: validate connectivity](../README.md#step-4-validate-connectivity).

```bash
cp terraform.tfvars.example terraform.tfvars
terraform init && terraform plan -out tfplan && terraform apply tfplan
```

This stage is meant to be destroyed and recreated as often as the POC needs (`terraform destroy`). Stages 1 and 2 are not affected.
