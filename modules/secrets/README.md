# Secrets Manager Module

This module creates AWS Secrets Manager secrets for RDS and PgAdmin credentials.

## Features

- Creates RDS credentials secret with randomly generated password
- Creates PgAdmin credentials secret with randomly generated password
- Configures 7-day recovery window for deleted secrets
- Structures RDS secret with keys: username, password, host, port, database
- Outputs secret ARNs for use in other modules

## Usage

```hcl
module "secrets" {
  source = "./modules/secrets"

  project_name  = "devsu-app"
  environment   = "production"
  db_name       = "devsu_app"
  db_username   = "postgres"
  rds_endpoint  = "mydb.123456789012.us-east-1.rds.amazonaws.com"
  rds_port      = 5432
  pgadmin_email = "admin@example.com"

  tags = {
    Environment = "production"
    Project     = "devsu-app"
  }
}
```

## Inputs

| Name | Description | Type | Default | Required |
|------|-------------|------|---------|----------|
| project_name | Project name for resource naming | string | - | yes |
| environment | Environment name (e.g., production, staging) | string | - | yes |
| db_name | Database name | string | - | yes |
| db_username | Database username | string | - | yes |
| rds_endpoint | RDS endpoint hostname | string | - | yes |
| rds_port | RDS port number | number | 5432 | no |
| pgadmin_email | PgAdmin default email | string | admin@example.com | no |
| tags | Tags to apply to resources | map(string) | {} | no |

## Outputs

| Name | Description |
|------|-------------|
| rds_secret_arn | ARN of the RDS credentials secret |
| rds_secret_id | ID of the RDS credentials secret |
| rds_secret_name | Name of the RDS credentials secret |
| rds_password | Generated RDS password (sensitive) |
| pgadmin_secret_arn | ARN of the PgAdmin credentials secret |
| pgadmin_secret_name | Name of the PgAdmin credentials secret |
| pgadmin_password | Generated PgAdmin password (sensitive) |

## Secret Structure

### RDS Credentials Secret

```json
{
  "username": "postgres",
  "password": "randomly-generated-32-char-password",
  "host": "mydb.123456789012.us-east-1.rds.amazonaws.com",
  "port": 5432,
  "database": "devsu_app"
}
```

### PgAdmin Credentials Secret

```json
{
  "email": "admin@example.com",
  "password": "randomly-generated-24-char-password"
}
```

## Notes

- Passwords are randomly generated using the `random_password` resource
- RDS password is 32 characters long with special characters
- PgAdmin password is 24 characters long with special characters
- Both secrets have a 7-day recovery window when deleted
- The RDS endpoint should be updated after RDS instance creation using a separate resource
