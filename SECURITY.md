# Security Policy

## Reporting a vulnerability

Please **do not** open a public issue for security problems.

Report vulnerabilities through [GitHub private vulnerability reporting](../../security/advisories/new). Include a description of the issue, the affected example, and steps to reproduce.

If you accidentally committed a credential (API key, secret, state file), revoke or rotate the credential right away. Removing it from the repository alone is not enough.

## Scope

This repository contains examples for testing and proof-of-concept work. Review the security settings of any example (networking, access control, secret handling) before you use it in production.

Issues in the Confluent Terraform provider or other upstream tools should be reported to the respective projects.
