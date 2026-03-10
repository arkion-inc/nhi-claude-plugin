---
description: Run AWS CLI commands for NHI infrastructure. Usage — /aws-ops <command>, e.g. /aws-ops eks list
---

Run the AWS CLI helper script from the plugin's `scripts/` directory.

The user's request is: `$ARGUMENTS`

## How to execute

Pick the right script based on the user's platform:

- **macOS / Linux** — `bash <plugin_dir>/scripts/aws-cli.sh <command> [args...]`
- **Windows** — `pwsh <plugin_dir>/scripts/aws-cli.ps1 <command> [args...]`

Where `<plugin_dir>` is the directory containing this command file.

Both scripts have identical commands and output.

## Mapping user input to script commands

| User says | Run |
|-----------|-----|
| `whoami` | `aws-cli whoami` |
| `eks list` | `aws-cli eks list` |
| `eks status <name>` | `aws-cli eks status <name>` |
| `rds list` | `aws-cli rds list` |
| `rds status [id]` | `aws-cli rds status [id]` |
| `ecr list` | `aws-cli ecr list` |
| `ecr images <repo>` | `aws-cli ecr images <repo>` |
| `s3 ls [bucket]` | `aws-cli s3 ls [bucket]` |
| `logs list [prefix]` | `aws-cli logs list [prefix]` |
| `logs tail <group>` | `aws-cli logs tail <group>` |
| `infra` | `aws-cli infra` |
| `help` | `aws-cli help` |

If `$ARGUMENTS` is empty, run `aws-cli help`.

Pass through any `--region` or `--profile` flags the user provides.
