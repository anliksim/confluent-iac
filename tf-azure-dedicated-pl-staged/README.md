# Confluent Cloud Dedicated cluster on Azure with Private Link (multi-stage Terraform)

This example sets up a **Confluent Cloud Dedicated Kafka cluster** in Azure **westeurope** (single-zone, 1 CKU). Clients reach the cluster privately through **Azure Private Link** from a **Hub VNet**. Bring your own Hub VNet, or let the optional stage 0 create a minimal one.

It follows the Confluent documentation guide [Use Azure Private Link with Dedicated clusters](https://docs.confluent.io/cloud/current/networking/private-links/azure-privatelink.html) step by step. Every step below names the matching section of that guide.

> [!WARNING]
> This is a community example for testing and proof-of-concept work. It is not an official Confluent product and is not supported by Confluent beyond the standard support for the [Confluent Terraform provider](https://registry.terraform.io/providers/confluentinc/confluent/latest). Review it carefully before you use it in production.
> Running it creates real, billable resources in Confluent Cloud and Azure. Dedicated clusters are billed per CKU-hour, so destroy the cluster when you don't need it (see [Cleanup](#cleanup)).

## Contents

1. [How it fits together](#how-it-fits-together)
2. [Prerequisites](#prerequisites)
3. [Step 0 (optional): Create a Hub VNet](#step-0-optional-create-a-hub-vnet)
4. [Step 1: Confluent Cloud network and Private Link Access](#step-1-confluent-cloud-network-and-private-link-access)
5. [Step 2: Private endpoints and DNS in the Hub VNet](#step-2-private-endpoints-and-dns-in-the-hub-vnet)
6. [Step 3: Create the Dedicated cluster](#step-3-create-the-dedicated-cluster)
7. [Step 4: Validate connectivity](#step-4-validate-connectivity)
8. [Troubleshooting](#troubleshooting)
9. [Cleanup](#cleanup)
10. [Production hardening](#production-hardening)
11. [File reference](#file-reference)

## How it fits together

```
 Azure: hub subscription (westeurope)                      Confluent Cloud (westeurope)
┌──────────────────────────────────────────────┐        ┌──────────────────────────────────┐
│ Hub VNet (existing, or stage 0)              │        │ Environment (Stream Gov. ADV.)   │
│  └─ PE subnet (existing, or stage 0)         │        │  └─ Network (PRIVATELINK,        │
│      ├─ private endpoint az1 ──────────────────────────────► Private Link service az1    │
│      ├─ private endpoint az2 ──────────────────────────────► Private Link service az2    │
│      └─ private endpoint az3 ──────────────────────────────► Private Link service az3    │
│                                              │        │       │                          │
│ Private DNS zone <network dns_domain>        │        │       └─ Dedicated cluster       │
│  *      A  ip-az1 ip-az2 ip-az3  (bootstrap) │        │          (SINGLE_ZONE, 1 CKU)    │
│  *.az1  A  ip-az1                (brokers)   │        │                                  │
│  *.az2  A  ip-az2                            │        │ Private Link Access:             │
│  *.az3  A  ip-az3                            │        │   hub subscription is            │
│  linked to Hub VNet                          │        │   auto-approved                  │
└──────────────────────────────────────────────┘        └──────────────────────────────────┘
```

The setup is split into three **independent Terraform root configurations (stages)**, plus an optional stage 0 for the Hub VNet and a one-off stage 4 for the connectivity check. Each stage has its own state, so you can destroy and recreate the cluster as often as the POC needs without touching the network.

| Stage | Directory | Creates | Lifecycle | Typically run by |
|---|---|---|---|---|
| 0 (optional) | `00-azure-hub-vnet` | Resource group, Hub VNet, private endpoint subnet, optional client subnet and ACI subnet | Long-lived. Skip it if you already have a Hub VNet | Azure network team |
| 1 | `01-confluent-network` | Confluent environment, Private Link network, Private Link Access | Long-lived (protected against destroy) | Confluent admin |
| 2 | `02-azure-private-endpoints` | 3 private endpoints, Private DNS zone, DNS records, VNet link | Long-lived. Often created manually, then **imported** | Azure network team |
| 3 | `03-dedicated-cluster` | Dedicated cluster, service account, role bindings, API keys | **Short-lived**: create and delete as needed | POC team |
| 4 | `04-connectivity-check` | Container group that runs the connectivity check once | **One-off**: created and destroyed by `scripts/run-connectivity-check.sh` | POC team |

Stages 2 and 3 read the outputs of stage 1, and stage 4 reads the outputs of stage 3, (network ID, DNS domain, service aliases) with `terraform_remote_state`. You never copy IDs between stages by hand. Stage 0 is independent of the others: it prints the values for stage 2's `terraform.tfvars` (`terraform output -raw stage_02_tfvars`).

## Prerequisites

**Tools.** Optionally, `devbox shell` (in this folder) provides the Azure CLI and the Confluent CLI:
- Terraform `>= 1.17` (see `.terraform-version`)
- Azure CLI
- optional: Confluent CLI, and `kcat` on the validation VM

**Confluent Cloud**
- A Cloud API key whose principal has the **OrganizationAdmin** role. Export it:
  ```bash
  export CONFLUENT_CLOUD_API_KEY="{Cloud API Key}"
  export CONFLUENT_CLOUD_API_SECRET="{Cloud API Secret}"
  ```

**Azure**
- A **Hub VNet** in `westeurope`, with a **subnet for the private endpoints**. If you don't have one, create it with [stage 0](#step-0-optional-create-a-hub-vnet). A /28 or larger is enough for three endpoints. Set the subnet's private endpoint network policies according to your organisation's policy. Azure's default is *Disabled*.
- Permissions in the hub subscription:
  - stage 0 only: **Contributor** (or Network Contributor plus permission to create resource groups) in the subscription
  - **Network Contributor** on the endpoint resource group and the subnet (`Microsoft.Network/virtualNetworks/subnets/join/action`)
  - **Private DNS Zone Contributor** on the DNS resource group
- Log in:
  ```bash
  az login
  az account set --subscription "<hub-subscription-id>"
  ```
- **Clients** (VMs, AKS, …) in the hub or in a spoke that resolves DNS through the hub. Spokes must be peered with the hub.

## Step 0 (optional): Create a Hub VNet

**Skip this step if you already have a Hub VNet and a subnet for the private endpoints.**

**What this does:** Creates a minimal Hub VNet for testing: a resource group (`rg-<prefix>-hub`), the VNet (`vnet-<prefix>-hub`, default `10.100.0.0/24`), a `/28` subnet for the private endpoints and two optional subnets: one for client VMs, and one delegated to Azure Container Instances (`create_aci_subnet`, on by default) for the one-off connectivity check in [Step 4](#step-4-validate-connectivity).

Stage 0 doesn't depend on stage 1, so you can run it before or after it. Use the same subscription and region as stage 1.

```bash
cd 00-azure-hub-vnet
cp terraform.tfvars.example terraform.tfvars   # subscription, region, owner tags, address ranges
terraform init
terraform plan -out tfplan
terraform apply tfplan
```

**Expected result**
```bash
terraform output -raw stage_02_tfvars
# azure_subscription_id        = "..."
# hub_vnet_name                = "vnet-cc-poc-hub"
# hub_vnet_resource_group_name = "rg-cc-poc-hub"
# subnet_name                  = "snet-private-endpoints"
# resource_group_name          = "rg-cc-poc-hub"
# create_resource_group        = false
```
Paste these values into `02-azure-private-endpoints/terraform.tfvars` in Step 2 (Path 2a). `terraform output -raw stage_04_tfvars` prints the values for stage 4 in the same way.

Choose an address space that doesn't overlap with networks you plan to peer or connect to the hub.

## Step 1: Confluent Cloud network and Private Link Access

**What this does:** Creates a Confluent Cloud environment and a Confluent Cloud network of type **PRIVATELINK** with **private DNS resolution**. It then registers your Azure hub subscription as a **Private Link Access**, so Confluent automatically approves private endpoint connections from that subscription.

**Doc sections:** *Identify a Confluent Cloud network you want to use, or set up a new Confluent Cloud network* and *Add a Private Link Access in Confluent Cloud*.

```bash
cd 01-confluent-network
cp terraform.tfvars.example terraform.tfvars   # set azure_subscription_id = hub subscription
terraform init
terraform plan -out tfplan
terraform apply tfplan
```

To reuse a network you already have, set `existing_environment_id` and `existing_network_id` in `terraform.tfvars`. It must be an Azure PRIVATELINK network in the same region.

**Expected result**
```bash
terraform output
# dns_domain                   = "dom123abc.westeurope.azure.confluent.cloud"
# private_link_service_aliases = { "1" = "s-xxxxx...privatelinkservice", "2" = ..., "3" = ... }
confluent network private-link access list --environment "$(terraform output -raw environment_id)"
# Status: READY   <- wait for READY before step 2
```

> The network's DNS resolution mode (`PRIVATE`) cannot be changed later. Stage 1 resources have `prevent_destroy = true`. See [Cleanup](#cleanup).

## Step 2: Private endpoints and DNS in the Hub VNet

**What this does:** Creates one **Azure private endpoint per Confluent zone** (3 in total) in the existing hub subnet. It then creates a **Private DNS zone** named after the network's DNS domain, with the records Confluent requires, and links the zone to the Hub VNet.

**Doc sections:** *Provision Private Link endpoints in Azure* and *Set up DNS records in Azure*.

**Why three endpoints for a single-zone cluster?** Confluent Cloud chooses the zone of a single-zone cluster, and a recreated cluster can land in a different zone. With endpoints in all three zones, you can recreate the cluster in stage 3 without changing anything here.

**DNS records created**

| Record | Type | Value | Purpose |
|---|---|---|---|
| `*` | A | IPs of all 3 endpoints | Bootstrap endpoint `lkc-xxxxx.<dns_domain>` |
| `*.az1` | A | endpoint IP in zone 1 | Brokers in zone 1 (`e-xxxx.az1.<dns_domain>`) |
| `*.az2` | A | endpoint IP in zone 2 | Brokers in zone 2 |
| `*.az3` | A | endpoint IP in zone 3 | Brokers in zone 3 |

Broker names change over time, so only these wildcard records are used. Never add records for individual brokers.

Choose **one** of the two paths.

### Path 2a: Terraform creates the resources

```bash
cd 02-azure-private-endpoints
cp terraform.tfvars.example terraform.tfvars   # hub VNet, subnet, resource group, owner tags
terraform init
terraform plan -out tfplan
terraform apply tfplan
```

### Path 2b: The resources already exist and you import them into Terraform

Use this path if the network team created the endpoints and DNS through the Azure portal, the CLI or a pipeline. The stage contains `import` blocks (`imports.tf`) that are turned on by a single variable.

1. **Collect the names of the existing resources** in the hub subscription:
   ```bash
   RG=<endpoint-resource-group>; DNS_RG=<dns-resource-group>; ZONE=$(terraform -chdir=../01-confluent-network output -raw dns_domain)

   # Private endpoints: name, NIC name, alias (shows which zone each endpoint is for), request message
   az network private-endpoint list -g "$RG" --query "[].{name:name, nic:customNetworkInterfaceName, \
     alias:manualPrivateLinkServiceConnections[0].privateLinkServiceId || privateLinkServiceConnections[0].privateLinkServiceId, \
     manual:length(manualPrivateLinkServiceConnections) > \`0\`, msg:manualPrivateLinkServiceConnections[0].requestMessage}" -o table

   # DNS zone, VNet link and records
   az network private-dns zone show -g "$DNS_RG" -n "$ZONE" --query id -o tsv
   az network private-dns link vnet list -g "$DNS_RG" -z "$ZONE" --query "[].name" -o tsv
   az network private-dns record-set a list -g "$DNS_RG" -z "$ZONE" --query "[].{name:name, ips:join(',', aRecords[].ipv4Address)}" -o table
   ```
   Match each endpoint to its zone by comparing its alias with `terraform -chdir=../01-confluent-network output private_link_service_aliases`.

2. **Describe the existing resources in `terraform.tfvars`.** Names that already follow the defaults (`pe-<prefix>-confluent-az<zone>`, `<prefix>-hub-link`) need no override.
   ```hcl
   import_existing              = true
   resource_group_name          = "rg-hub-privatelink"   # endpoint resource group
   dns_zone_resource_group_name = "rg-private-dns"        # if different
   private_endpoint_names       = { "1" = "pe-confluent-1", "2" = "pe-confluent-2", "3" = "pe-confluent-3" }
   private_endpoint_nic_names   = { "1" = "pe-confluent-1-nic", "2" = "pe-confluent-2-nic", "3" = "pe-confluent-3-nic" }
   private_endpoint_is_manual_connection = true            # "manual" column from step 1
   private_endpoint_request_message      = null            # "msg" column from step 1 (null if empty)
   vnet_link_name               = "link-vnet-hub"
   ```

3. **Plan and check that only imports happen:**
   ```bash
   terraform init
   terraform plan -out tfplan
   # Goal: "Plan: 9 to import, 0 to add, 0 to change, 0 to destroy."
   #       (3 endpoints + 1 zone + 1 hub VNet link + 1 bootstrap record + 3 zonal records)
   ```
   - **"must be replaced"** on an endpoint: an immutable attribute differs, most often the NIC name, `is_manual_connection`, `request_message` or the subnet. Fix the variable and plan again. **Never apply a plan that replaces existing endpoints**, because their IPs would change.
   - **"update in-place"**: usually tags or the TTL. These are harmless. Accept them, or match the variables to the existing values.
   - **"to add"** for a resource you expected to import: the name in tfvars doesn't match. Check step 1 again.
   - Existing links to *additional* VNets aren't covered by the import blocks. Import them with the CLI, see below.

4. **Apply:** `terraform apply tfplan`. Once imported, the resources are fully managed by Terraform. You can leave `import_existing = true`, because imports that already happened are no-ops, or set it back to `false`.

Alternatives, if you prefer them:
- `terraform import 'azurerm_private_endpoint.confluent["1"]' <resource-id>` imports one resource at a time from the CLI. Quote record IDs, because the bootstrap record's ID literally ends in `/A/*`.
- `terraform plan -generate-config-out=generated.tf` shows how Terraform sees an existing resource.

### Expected result (both paths)

```bash
terraform output private_endpoint_ips     # { "1" = "10.x.x.4", "2" = "10.x.x.5", "3" = "10.x.x.6" }
az network private-endpoint show -g <rg> -n <endpoint> \
  --query "manualPrivateLinkServiceConnections[0].privateLinkServiceConnectionState.status || privateLinkServiceConnections[0].privateLinkServiceConnectionState.status"
# "Approved"
```

> **Custom DNS in the hub?** If clients use custom DNS servers (Azure DNS Private Resolver, Azure Firewall DNS proxy, domain controllers), link the zone to the VNet where those servers resolve, usually the hub. Make sure they forward `confluent.cloud` (or everything) to Azure DNS `168.63.129.16`. Spokes that use Azure-provided DNS directly need their own link: use `additional_vnet_ids_to_link`.

## Step 3: Create the Dedicated cluster

**What this does:** Creates a **Dedicated cluster** (SINGLE_ZONE, 1 CKU) in the Private Link network. It also creates an `app-manager` service account with `CloudClusterAdmin` on the cluster and `ResourceOwner` on all Schema Registry subjects, plus Kafka and Schema Registry API keys for it.

```bash
cd 03-dedicated-cluster
cp terraform.tfvars.example terraform.tfvars
terraform init
terraform plan -out tfplan
terraform apply tfplan          # provisioning a Dedicated cluster can take an hour or more
```

**Expected result**
```bash
terraform output kafka_bootstrap_endpoint   # SASL_SSL://lkc-xxxxx.dom123abc.westeurope.azure.confluent.cloud:9092
terraform output kafka_cluster_zones        # e.g. ["2"]: only the az2 endpoint carries broker traffic
terraform output -raw kafka_api_key
terraform output -raw kafka_api_secret
terraform output -raw schema_registry_api_key
terraform output -raw schema_registry_api_secret
```

Terraform runs **outside** the private network and cannot reach the cluster. For that reason the Kafka API key skips its readiness check (`disable_wait_for_ready`), and topics and ACLs are not managed here. Manage them from inside the private network.

## Step 4: Validate connectivity

**What this does:** Checks DNS, network and Kafka connectivity from a client inside the private network.

**Doc sections:** *Validate connectivity* and *Troubleshoot broker connectivity issues*.

`scripts/validate-connectivity.sh` must run **inside the private network**. Choose one of the two paths.

### Path 4a: One-off container with Terraform (stage 4)

**What this does:** Stage `04-connectivity-check` runs the script once in a short-lived **Azure Container Instances** container, in a subnet of the Hub VNet. The container uses the VNet's DNS and routing like any other client. `scripts/run-connectivity-check.sh` applies the stage, waits for the container to finish, prints its output and destroys the stage again. You don't need a VM.

Requirements:
- a subnet delegated to `Microsoft.ContainerInstance/containerGroups`. Stage 0 creates one when `create_aci_subnet = true` (the default). With your own Hub VNet, create a dedicated subnet (a /28 is enough) with this delegation.
- the az CLI logged in to the hub subscription. It reads the container's state and logs.
- outbound internet access from the subnet, because the default Alpine image installs bash, dig, openssl and kcat at startup. The image itself, `public.ecr.aws/docker/library/alpine`, is pulled from Amazon ECR Public, which mirrors the official Docker images. ECR Public is used instead of Docker Hub because anonymous Docker Hub pulls from Azure Container Instances often hit rate limits. If the hub routes traffic through a firewall that blocks this, set `image` to an image in a registry you can reach that already contains the tools, and set `install_tools = false`.

```bash
cd 04-connectivity-check
cp terraform.tfvars.example terraform.tfvars   # with stage 0: terraform -chdir=../00-azure-hub-vnet output -raw stage_04_tfvars
cd ..
scripts/run-connectivity-check.sh              # or: devbox run connectivity-check
```

The script output appears in the apply output, prefixed with `terraform_data.result (local-exec):`. The apply, and therefore the wrapper script, fails if any check fails. The stage is destroyed in both cases. Set `KEEP=true` to keep the container group for debugging, then run `terraform destroy` in `04-connectivity-check`.

Stage 4 reads the bootstrap endpoint and the Kafka API key from stage 3. If you recreate the cluster, run the check again.

### Path 4b: Run the script on a VM

Copy `scripts/validate-connectivity.sh` to a **VM in the Hub VNet** (stage 0's client subnet works), or in a spoke that resolves DNS through the hub, and run it:

```bash
# on your workstation
cd 03-dedicated-cluster
BOOTSTRAP=$(terraform output -raw kafka_bootstrap_endpoint)
KEY=$(terraform output -raw kafka_api_key); SECRET=$(terraform output -raw kafka_api_secret)

# on the VM (kcat is optional but enables the broker checks: sudo apt-get install -y kcat)
./validate-connectivity.sh "$BOOTSTRAP" "$KEY" "$SECRET"
```

### What the checks mean

| Check | Success looks like |
|---|---|
| 1. DNS | Bootstrap host and `*.az1/2/3` names resolve to the **private** endpoint IPs from step 2 |
| 2. TCP + TLS | TLS handshake succeeds on the bootstrap host, ports **9092** and **443** |
| 3. Kafka | `kcat -L` returns metadata, and every broker resolves to a private IP and accepts TLS on 9092 |

For a functional test, produce and consume a message:
```bash
confluent login
confluent kafka topic create test --cluster <lkc-id> --environment <env-id>
confluent kafka topic produce test --cluster <lkc-id> --api-key "$KEY" --api-secret "$SECRET"
confluent kafka topic consume test --cluster <lkc-id> --api-key "$KEY" --api-secret "$SECRET" --from-beginning
```

## Troubleshooting

| Symptom | Likely cause | Fix |
|---|---|---|
| Endpoint connection is **Pending** or **Rejected** | The endpoint's subscription isn't registered as Private Link Access | Endpoints must be in `azure_subscription_id` of stage 1. Check `confluent network private-link access list` |
| Bootstrap host returns **NXDOMAIN** | Zone isn't linked to the VNet whose DNS the client uses, or has the wrong name | Zone name must equal stage 1's `dns_domain`. Link the VNet that hosts the DNS servers (hub). Check forwarding to `168.63.129.16` |
| Bootstrap host resolves to a **public IP** | The client doesn't use the Private DNS zone (custom DNS without forwarding, or a laptop or VPN) | Run from inside the hub or a spoke, or fix conditional forwarding for `confluent.cloud` |
| Bootstrap works, **producing or consuming hangs** | A zonal record `*.azN` is missing or points to the wrong endpoint | Compare `terraform output private_endpoint_ips` (stage 2) with `dig +short x.azN.<dns_domain>` |
| DNS fine, **TCP 9092/443 times out** | NSG on the endpoint subnet, a UDR to a firewall, or missing firewall rules | Allow 9092 and 443 from clients to the endpoint subnet. With endpoint network policies enabled, NSGs and UDRs apply to endpoints |
| TCP open, **TLS fails** | Firewall does TLS inspection or rewriting | Exclude `*.confluent.cloud` from TLS inspection |
| `kcat` reports **authentication failure** | Wrong or not yet propagated API key | API keys can take a few minutes to become active after creation |
| Terraform can't create topics/ACLs, or the API key times out | Terraform runs outside the private network | Expected. Manage data-plane resources from inside the network |
| Stage 4 fails with `RegistryErrorResponse` from `docker.io` | The image is pulled anonymously from Docker Hub, which rate-limits Azure Container Instances | Keep the default ECR Public image (`public.ecr.aws/docker/library/alpine`), or use an image from a registry you control |
| Schema Registry, Confluent CLI login or new ksqlDB fail from clients | These need outbound internet | Allow outbound HTTPS to `*.confluent.cloud`, or use the private Schema Registry endpoint (`terraform output schema_registry_private_endpoint`) |

## Cleanup

**Recreate the cluster** (POC loop). Only stage 3 is affected: the network, endpoints and DNS stay.
```bash
cd 03-dedicated-cluster
terraform destroy
terraform apply
```
The new cluster gets a new ID, new bootstrap endpoint and new API keys. Distribute them to clients again.

**Full teardown.** Run the stages in reverse order: (4) → 3 → 2 → 1 → 0. Stage 4 only exists if a connectivity check was kept with `KEEP=true` or interrupted.
```bash
terraform -chdir=04-connectivity-check destroy        # only if stage 4 still exists
terraform -chdir=03-dedicated-cluster destroy
terraform -chdir=02-azure-private-endpoints destroy   # also deletes imported resources. Skip if the network team owns them
scripts/destroy.sh 01-confluent-network               # or: devbox run destroy 01-confluent-network
terraform -chdir=00-azure-hub-vnet destroy            # only if you created the Hub VNet with stage 0
```
Stage 1 resources are protected with `prevent_destroy = true`. `scripts/destroy.sh` writes a temporary [override file](https://developer.hashicorp.com/terraform/language/files/override) that lifts the protection for one destroy run and deletes it afterwards. Your `.tf` files are never changed.

Azure won't delete the stage 0 VNet while other resources (VMs, peerings, endpoints) still use it. Remove them first.

To give stage 2 back to the network team instead of deleting it, remove the resources from state with `terraform state rm …`, or use `removed` blocks.

## Production hardening

- **Remote state:** enable the `azurerm` backend in each stage's `backend.tf`, and switch the `terraform_remote_state` data sources in stages 2 and 3 to it. Stage 3 state contains API secrets.
- **High availability:** `cluster_availability = "MULTI_ZONE"` with `cluster_cku >= 2`. Stage 2 already covers all zones.
- **Secrets:** store the API keys in a vault such as Azure Key Vault instead of reading Terraform outputs.
- **Separation of duties:** stages 0–4 can run under different identities. Stages 0 and 2 need only Azure permissions (stage 4 also reads stage 3 state), and stages 1 and 3 only Confluent permissions.

## File reference

| Path | Purpose |
|---|---|
| `00-azure-hub-vnet/` | Optional stage 0: resource group, Hub VNet, private endpoint and client subnets |
| `01-confluent-network/` | Stage 1: environment, PRIVATELINK network, Private Link Access |
| `02-azure-private-endpoints/` | Stage 2: private endpoints, Private DNS zone, records, VNet links. `imports.tf` holds the import blocks |
| `03-dedicated-cluster/` | Stage 3: Dedicated cluster, service account, role bindings, API keys |
| `04-connectivity-check/` | Stage 4: one-off Azure Container Instances container that runs the connectivity check. `wait-for-result.sh` waits for it and reports the result |
| `scripts/destroy.sh` | Destroys a stage, temporarily lifting `prevent_destroy` |
| `scripts/validate-connectivity.sh` | DNS, TLS and Kafka connectivity checks, run from inside the private network |
| `scripts/run-connectivity-check.sh` | Runs stage 4 once: apply, print the result, destroy |
| `devbox.json` | Tooling and shortcuts (`devbox run check`, `fmt`, `destroy`, `validate`, `connectivity-check`) |

Every stage uses the same file layout:

| File | Purpose |
|---|---|
| `versions.tf` | Terraform and provider version constraints |
| `providers.tf` | Provider configuration (credentials from environment variables) |
| `backend.tf` | Remote state template (commented out) |
| `variables.tf` | Input variables with validation |
| `locals.tf` | Derived values |
| `data.tf` | Remote state of earlier stages and lookups of existing resources (stages 2–4) |
| `confluent.tf` / `main.tf` | Resources |
| `outputs.tf` | Outputs (secrets marked sensitive) |
| `terraform.tfvars.example` | Example values. Copy to `terraform.tfvars` (gitignored) |

---

<sub>Last tested: 2 December 2026 on Ubuntu Linux (kernel 7.0.0-43-generic, x86_64) with Terraform 1.17.2, Confluent Terraform provider 2.96.0 and AzureRM provider 5.15.0.</sub>
