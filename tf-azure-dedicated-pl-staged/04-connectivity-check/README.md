# Stage 4: One-off connectivity check

Runs `scripts/validate-connectivity.sh` once from **inside the Hub VNet**, in a short-lived Azure Container Instances (ACI) container. It then prints the result and deletes the container again. You don't need a VM.

Full instructions: [root README, Step 4](../README.md#step-4-validate-connectivity).

```bash
cp terraform.tfvars.example terraform.tfvars
az login && az account set --subscription <hub-subscription-id>
../scripts/run-connectivity-check.sh    # apply, wait, print result, destroy
```

- Needs stage 3 (bootstrap endpoint and Kafka API key, read with `terraform_remote_state`) and a subnet delegated to `Microsoft.ContainerInstance/containerGroups`. Stage 0 creates one (`create_aci_subnet`).
- The apply fails if any check fails. The wrapper script destroys the stage either way. Set `KEEP=true` to keep the container group for debugging.
- The default image is Alpine from Amazon ECR Public (`public.ecr.aws/docker/library/alpine`), a mirror of the official Docker images. It's used instead of Docker Hub, whose anonymous pulls from Azure Container Instances often hit rate limits. The image installs the tools at startup, which needs outbound internet access. For locked-down networks, set `image` to an image that already contains bash, dig, openssl and kcat, and set `install_tools = false`.
- The state contains the Kafka API secret while the stage exists.
