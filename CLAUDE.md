# CLAUDE.md

Guidance for Claude Code (and other AI assistants) working in this repository.

## What this repo is

A monorepo of community Infrastructure-as-Code examples for Confluent Cloud. Terraform today; Pulumi and other tools will follow. MIT licensed.

## Layout

- Flat structure: every example (or group of examples) is a **top-level folder**.
- `terraform/` is a legacy grouping; its examples will be moved into their own top-level folders later. Don't add new examples under it.
- **Every top-level folder must be listed in the "Repository structure" table in the root `README.md`** with a one-line description. Update the table whenever you add, rename, or remove a top-level folder.

## Adding or changing an example

Follow [CONTRIBUTING.md](CONTRIBUTING.md). In short:

- Self-contained folder with its own `README.md` (what it provisions, prerequisites, setup, cleanup).
- Pin tool and provider versions.
- End the example `README.md` with a "Last tested" footnote (date, OS, tool and provider versions). Update it when the example is re-tested.
- Use a configurable prefix (e.g. `use_prefix`) or random suffix for resource names.
- Run `terraform fmt -recursive` and `terraform validate` for Terraform code.

## Rules

- Never commit secrets, real `*.tfvars` values, state files, or Pulumi stack secrets. Use placeholders like `{Cloud API Key}` in docs.
- Keep the README disclaimer intact: community examples for testing and proofs of concept, not an official Confluent product, no support beyond the standard Confluent Terraform provider support, review before production use.
- Write docs for a general public audience in plain, neutral language.
