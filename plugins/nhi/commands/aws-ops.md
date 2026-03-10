---
description: Run AWS CLI commands for NHI infrastructure. Usage — /aws-ops <command>, e.g. /aws-ops eks list
---

Run the AWS CLI helper script located at `scripts/aws-cli.sh` inside the plugin directory.

The user's request is: `$ARGUMENTS`

## How to execute

Use the Bash tool to run:

```
bash <plugin_dir>/scripts/aws-cli.sh <command> [args...]
```

Where `<plugin_dir>` is the directory containing this command file.

## Mapping user input to script commands

| User says | Run |
|-----------|-----|
| `whoami` | `aws-cli.sh whoami` |
| `eks list` | `aws-cli.sh eks list` |
| `eks status <name>` | `aws-cli.sh eks status <name>` |
| `rds list` | `aws-cli.sh rds list` |
| `rds status [id]` | `aws-cli.sh rds status [id]` |
| `ecr list` | `aws-cli.sh ecr list` |
| `ecr images <repo>` | `aws-cli.sh ecr images <repo>` |
| `s3 ls [bucket]` | `aws-cli.sh s3 ls [bucket]` |
| `logs list [prefix]` | `aws-cli.sh logs list [prefix]` |
| `logs tail <group>` | `aws-cli.sh logs tail <group>` |
| `infra` | `aws-cli.sh infra` |
| `help` | `aws-cli.sh help` |

If `$ARGUMENTS` is empty, run `aws-cli.sh help`.

Pass through any `--region` or `--profile` flags the user provides.
