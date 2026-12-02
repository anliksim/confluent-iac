# Confluent IaC

Community Infrastructure-as-Code examples for [Confluent Cloud](https://www.confluent.io/confluent-cloud/).
Terraform examples are available today. Pulumi and other tools will follow.

> [!WARNING]
> These are community examples. They are not an official Confluent product and are not supported by Confluent beyond the standard support for the [Confluent Terraform provider](https://registry.terraform.io/providers/confluentinc/confluent/latest).
> The examples are meant for testing and proof-of-concept work. Review any example carefully before you use it in production.
> Running them creates real Confluent Cloud resources, which may cost money.

## Repository structure

This is a monorepo with a flat layout: each example or group of examples lives in its own top-level folder.

| Folder | Description |
|---|---|
| [`terraform/`](terraform/) | Terraform examples for Confluent Cloud: a simple cluster setup, an organization setup split across two pipelines, and local user management. *Structure to be updated: these examples will move into their own top-level folders.* |
| [`tf-azure-dedicated-pl-staged/`](tf-azure-dedicated-pl-staged/) | Confluent Cloud Dedicated cluster on Azure with Private Link, split into Terraform stages: optional Hub VNet, Confluent network, Azure private endpoints and DNS (with optional import of existing resources), cluster, and a one-off connectivity check in Azure Container Instances. |
| [`.github/`](.github/) | Issue and pull request templates. |

New examples are added as new top-level folders. Each folder has its own `README.md` with setup instructions.

## Prerequisites

### Cloud API key

To run the examples against Confluent Cloud, you need a Cloud API key.

Create one in the Confluent Cloud UI or with the [Confluent CLI](https://docs.confluent.io/confluent-cli/current/overview.html):

```sh
confluent login
confluent api-key create --resource cloud --description "Cloud API key for IaC"
```

## Related resources

- [Terraform Provider for Confluent: examples](https://github.com/confluentinc/terraform-provider-confluent/tree/master/examples/configurations) (official provider examples)
- [Confluent Sentinel Policies for Terraform](https://github.com/confluentinc/policy-library-confluent-terraform) (Policy-as-Code examples)

## Contributing

Contributions are welcome. See [CONTRIBUTING.md](CONTRIBUTING.md) for how to add or improve an example.

## Security

Please do not report security issues in public issues. See [SECURITY.md](SECURITY.md).

## License

This project is licensed under the [MIT License](LICENSE).
