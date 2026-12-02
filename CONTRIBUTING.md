# Contributing

Thanks for your interest in contributing! Bug fixes, improvements to existing examples, and new examples are all welcome.

## Reporting issues

Use [GitHub Issues](../../issues) to report a bug or request a new example. Include the example folder, the tool and provider versions, and the error output (with secrets removed).

## Adding an example

1. Create a new **top-level folder** with a short, descriptive, kebab-case name (for example `private-networking-aws`).
2. Keep the example self-contained. Someone should be able to `cd` into the folder and run it.
3. Add a `README.md` to the folder that covers:
   - what the example provisions
   - prerequisites (tools, accounts, permissions)
   - setup and run steps
   - how to clean up (for example `terraform destroy`)
   - a "Last tested" footnote at the end: date, operating system, and tool and provider versions. Update it whenever you re-test the example.
4. Pin tool and provider versions.
5. Add the folder to the **Repository structure** table in the root [README.md](README.md) with a one-line description, in the same pull request.

## Guidelines

- **Never commit secrets or state.** No API keys, `*.tfvars` files with real values, `*.tfstate` files, or Pulumi stack configs with secrets. Use placeholders such as `{Cloud API Key}` in docs.
- Use a configurable prefix or random suffix for resource names so examples can run side by side in a shared organization.
- Format and validate before you open a pull request:
  - Terraform: `terraform fmt -recursive` and `terraform validate`
  - Other tools: use the tool's standard formatter and linter
- Keep changes focused. One example or fix per pull request is easiest to review.

## Pull requests

1. Fork the repository and create a branch.
2. Make your changes and test them against a Confluent Cloud environment.
3. Open a pull request and fill in the template.

## License

By contributing, you agree that your contributions are licensed under the [MIT License](LICENSE).
