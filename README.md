# terraform-aws-rds-module

A production-ready Terraform module for **AWS RDS** — supporting both **RDS instances** (MySQL, PostgreSQL, MariaDB, Oracle, SQL Server) and **Aurora clusters** (MySQL-compatible and PostgreSQL-compatible, including Serverless v2).

Structured to match [`terraform-aws-ec2-module`](https://github.com/sunilp303/terraform-aws-ec2-module) and [`terraform-aws-ecs-module`](https://github.com/sunilp303/terraform-aws-ecs-module).

---

## Features

- ✅ RDS instances: MySQL, PostgreSQL, MariaDB, Oracle, SQL Server
- ✅ Aurora clusters: MySQL-compatible, PostgreSQL-compatible
- ✅ Aurora Serverless v2 (ACU-based auto scaling)
- ✅ Multi-AZ for RDS, multiple cluster instances for Aurora
- ✅ Read replica support (`replicate_source_db`)
- ✅ Random password generation → stored in **Secrets Manager** (connection string included)
- ✅ RDS-native managed password (`manage_master_user_password`)
- ✅ DB subnet group, parameter group, cluster parameter group, option group
- ✅ gp3 storage with provisioned IOPS and throughput
- ✅ Enhanced Monitoring with auto-created IAM role
- ✅ Performance Insights
- ✅ CloudWatch log exports
- ✅ CloudWatch alarms: CPU, free storage, freeable memory, DB connections
- ✅ VPC security group with fine-grained ingress/egress (no inline rules)
- ✅ IAM database authentication + policy generation
- ✅ Storage encryption with custom KMS key support
- ✅ Deletion protection enabled by default

---

## Usage

### RDS PostgreSQL (single instance)

```hcl
module "rds" {
  source = "github.com/sunilp303/terraform-aws-rds-module"

  identifier     = "my-postgres"
  engine         = "postgres"
  engine_version = "15.5"
  family         = "postgres15"
  instance_class = "db.t3.medium"

  db_name  = "appdb"
  username = "dbadmin"

  allocated_storage     = 50
  max_allocated_storage = 200
  storage_encrypted     = true

  vpc_id     = "vpc-0abc1234"
  subnet_ids = ["subnet-aaa", "subnet-bbb", "subnet-ccc"]

  security_group_ingress_rules = [
    {
      from_port   = 5432
      to_port     = 5432
      protocol    = "tcp"
      cidr_ipv4   = "10.0.0.0/8"
      description = "PostgreSQL from private subnets"
    }
  ]

  tags = { Environment = "prod" }
}
```

### Aurora PostgreSQL — Serverless v2

```hcl
module "aurora" {
  source = "github.com/sunilp303/terraform-aws-rds-module"

  identifier     = "aurora-pg"
  engine         = "aurora-postgresql"
  engine_version = "15.5"
  family         = "aurora-postgresql15"
  instance_class = "db.serverless"

  serverlessv2_scaling_configuration = {
    min_capacity = 0.5
    max_capacity = 32
  }

  cluster_instances = {
    "writer"   = { promotion_tier = 0 }
    "reader-1" = { promotion_tier = 1 }
  }

  db_name  = "appdb"
  username = "dbadmin"

  vpc_id     = "vpc-0abc1234"
  subnet_ids = ["subnet-aaa", "subnet-bbb"]

  tags = { Environment = "prod" }
}
```

### RDS with Read Replica

```hcl
# Primary
module "rds_primary" {
  source     = "github.com/sunilp303/terraform-aws-rds-module"
  identifier = "pg-primary"
  engine     = "postgres"
  ...
}

# Replica
module "rds_replica" {
  source              = "github.com/sunilp303/terraform-aws-rds-module"
  identifier          = "pg-replica"
  replicate_source_db = module.rds_primary.db_instance_arn
  instance_class      = "db.r7g.large"
  engine              = "postgres"
  engine_version      = "15.5"
  family              = "postgres15"

  create_random_password = false
  store_password_in_secrets_manager = false
  ...
}
```

---

## Examples

| Example | Description |
|---------|-------------|
| [`examples/aurora-postgresql`](examples/aurora-postgresql/main.tf) | Aurora PostgreSQL Serverless v2, 1 writer + 1 reader |
| [`examples/rds-mysql`](examples/rds-mysql/main.tf) | RDS MySQL Multi-AZ, gp3 IOPS, audit option group |
| [`examples/rds-postgresql`](examples/rds-postgresql/main.tf) | RDS PostgreSQL primary + cross-region read replica |

---

## Requirements

| Name      | Version  |
|-----------|----------|
| terraform | >= 1.3.0 |
| aws       | >= 5.0   |
| random    | >= 3.0   |

---

## Inputs

### General

| Name | Description | Type | Default | Required |
|------|-------------|------|---------|----------|
| `identifier` | Unique name for the RDS instance or Aurora cluster | `string` | — | **yes** |
| `tags` | Tags to assign to all resources | `map(string)` | `{}` | no |

### Engine

| Name | Description | Type | Default | Required |
|------|-------------|------|---------|----------|
| `engine` | DB engine (mysql, postgres, aurora-postgresql, etc.) | `string` | — | **yes** |
| `engine_version` | Engine version | `string` | — | **yes** |
| `engine_mode` | Aurora engine mode: provisioned or serverless | `string` | `"provisioned"` | no |
| `family` | Parameter group family | `string` | `null` | no |
| `major_engine_version` | Major version for option group (MySQL/Oracle/SQL Server) | `string` | `null` | no |

### Instance & Storage

| Name | Description | Type | Default | Required |
|------|-------------|------|---------|----------|
| `instance_class` | DB instance class | `string` | `"db.t3.micro"` | no |
| `multi_az` | Enable Multi-AZ (non-Aurora) | `bool` | `false` | no |
| `allocated_storage` | Initial storage in GiB | `number` | `20` | no |
| `max_allocated_storage` | Max storage for autoscaling in GiB | `number` | `100` | no |
| `storage_type` | gp2, gp3, io1, io2 | `string` | `"gp3"` | no |
| `storage_encrypted` | Enable encryption | `bool` | `true` | no |
| `kms_key_id` | KMS key ARN for encryption | `string` | `null` | no |
| `iops` | Provisioned IOPS | `number` | `null` | no |
| `storage_throughput` | MiBps throughput (gp3 only) | `number` | `null` | no |

### Credentials & Secrets

| Name | Description | Type | Default | Required |
|------|-------------|------|---------|----------|
| `db_name` | Initial database name | `string` | `null` | no |
| `username` | Master username | `string` | `"admin"` | no |
| `create_random_password` | Auto-generate master password | `bool` | `true` | no |
| `random_password_length` | Generated password length | `number` | `32` | no |
| `manage_master_user_password` | Use RDS-native Secrets Manager password | `bool` | `false` | no |
| `store_password_in_secrets_manager` | Store generated password in Secrets Manager | `bool` | `true` | no |
| `secret_name` | Secrets Manager secret name | `string` | `null` | no |
| `secret_kms_key_id` | KMS key for secret encryption | `string` | `null` | no |

### Networking

| Name | Description | Type | Default | Required |
|------|-------------|------|---------|----------|
| `vpc_id` | VPC ID | `string` | `null` | no |
| `subnet_ids` | Subnet IDs for DB subnet group | `list(string)` | `[]` | no |
| `create_security_group` | Create a dedicated SG | `bool` | `true` | no |
| `security_group_ingress_rules` | Ingress rules | `list(any)` | `[]` | no |
| `security_group_egress_rules` | Egress rules | `list(any)` | allow all | no |
| `vpc_security_group_ids` | Additional SG IDs | `list(string)` | `[]` | no |
| `publicly_accessible` | Expose DB publicly | `bool` | `false` | no |

### Backup & Maintenance

| Name | Description | Type | Default |
|------|-------------|------|---------|
| `backup_retention_period` | Days to retain backups | `number` | `7` |
| `backup_window` | Backup window (UTC) | `string` | `"03:00-04:00"` |
| `maintenance_window` | Maintenance window | `string` | `"sun:04:00-sun:05:00"` |
| `skip_final_snapshot` | Skip snapshot on delete | `bool` | `false` |
| `apply_immediately` | Apply changes immediately | `bool` | `false` |
| `auto_minor_version_upgrade` | Auto minor upgrades | `bool` | `true` |
| `deletion_protection` | Enable deletion protection | `bool` | `true` |

### Monitoring

| Name | Description | Type | Default |
|------|-------------|------|---------|
| `monitoring_interval` | Enhanced Monitoring interval (seconds) | `number` | `60` |
| `create_monitoring_role` | Create Enhanced Monitoring IAM role | `bool` | `true` |
| `performance_insights_enabled` | Enable Performance Insights | `bool` | `true` |
| `performance_insights_retention_period` | PI retention days (7 or 731) | `number` | `7` |
| `enabled_cloudwatch_logs_exports` | Log types to export to CW | `list(string)` | `[]` |

### CloudWatch Alarms

| Name | Description | Type | Default |
|------|-------------|------|---------|
| `create_cloudwatch_alarms` | Create standard CW alarms | `bool` | `true` |
| `alarm_cpu_threshold` | CPU alarm threshold (%) | `number` | `80` |
| `alarm_free_storage_threshold` | Free storage threshold (bytes) | `number` | `5 GiB` |
| `alarm_freeable_memory_threshold` | Freeable memory threshold (bytes) | `number` | `256 MiB` |
| `alarm_db_connections_threshold` | DB connections threshold | `number` | `100` |
| `alarm_actions` | SNS ARNs for ALARM state | `list(string)` | `[]` |

### Aurora-specific

| Name | Description | Type | Default |
|------|-------------|------|---------|
| `cluster_instances` | Map of cluster instance configs | `any` | `{"1": {}}` |
| `serverlessv2_scaling_configuration` | Serverless v2: `{ min_capacity, max_capacity }` ACUs | `object` | `null` |
| `scaling_configuration` | Serverless v1 scaling block | `any` | `null` |
| `aurora_storage_type` | `aurora-iopt1` for I/O optimized | `string` | `null` |

---

## Outputs

| Name | Description |
|------|-------------|
| `db_instance_endpoint` | RDS instance connection endpoint |
| `db_instance_address` | RDS instance hostname |
| `db_instance_arn` | RDS instance ARN |
| `cluster_endpoint` | Aurora writer endpoint |
| `cluster_reader_endpoint` | Aurora reader endpoint |
| `cluster_arn` | Aurora cluster ARN |
| `db_subnet_group_id` | Subnet group ID |
| `security_group_id` | Security group ID |
| `enhanced_monitoring_role_arn` | Enhanced Monitoring IAM role ARN |
| `secret_arn` | Secrets Manager secret ARN |
| `secret_name` | Secrets Manager secret name |
| `db_master_password` | Generated master password (sensitive) |
| `cloudwatch_alarm_cpu_arn` | CPU alarm ARN |
| `cloudwatch_alarm_free_storage_arn` | Free storage alarm ARN |
| `iam_auth_policy_arn` | IAM auth policy ARN |

---

## Retrieve Password from Secrets Manager

```bash
aws secretsmanager get-secret-value \
  --secret-id "my-postgres/master-password" \
  --query SecretString \
  --output text | jq .
```

---

## Supported Engines

| Engine | `engine` value | `family` example |
|--------|---------------|------------------|
| PostgreSQL | `postgres` | `postgres15` |
| MySQL | `mysql` | `mysql8.0` |
| MariaDB | `mariadb` | `mariadb10.11` |
| Aurora PostgreSQL | `aurora-postgresql` | `aurora-postgresql15` |
| Aurora MySQL | `aurora-mysql` | `aurora-mysql8.0` |
| Oracle EE | `oracle-ee` | `oracle-ee-21` |
| SQL Server SE | `sqlserver-se` | `sqlserver-se-15.0` |

---

## License

MIT — see [LICENSE](LICENSE)

---

## Author

[Sunil Pawar](https://github.com/sunilp303)
