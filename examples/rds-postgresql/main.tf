##############################################################
# Example: RDS PostgreSQL with Read Replica
##############################################################

terraform {
  required_version = ">= 1.3.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = ">= 5.0"
    }
  }
}

provider "aws" {
  region = "us-east-1"
}

locals {
  name        = "pg-prod"
  environment = "prod"
  tags = {
    Environment = local.environment
    Project     = local.name
    ManagedBy   = "Terraform"
  }
}

data "aws_vpc" "selected" {
  tags = { Name = "main" }
}

data "aws_subnets" "private" {
  filter {
    name   = "vpc-id"
    values = [data.aws_vpc.selected.id]
  }
  tags = { Tier = "private" }
}

##############################################################
# Primary
##############################################################
module "rds_postgresql" {
  source = "../../"

  identifier = local.name

  engine         = "postgres"
  engine_version = "15.5"
  family         = "postgres15"
  instance_class = "db.r7g.large"
  multi_az       = true

  allocated_storage     = 100
  max_allocated_storage = 500
  storage_type          = "gp3"
  storage_encrypted     = true

  db_name                           = "appdb"
  username                          = "dbadmin"
  create_random_password            = true
  store_password_in_secrets_manager = true

  vpc_id     = data.aws_vpc.selected.id
  subnet_ids = data.aws_subnets.private.ids

  create_security_group = true
  security_group_ingress_rules = [
    {
      from_port   = 5432
      to_port     = 5432
      protocol    = "tcp"
      cidr_ipv4   = data.aws_vpc.selected.cidr_block
      description = "PostgreSQL from within VPC"
    }
  ]

  parameters = [
    { name = "log_connections", value = "1" },
    { name = "log_disconnections", value = "1" },
    { name = "log_min_duration_statement", value = "1000" },
    { name = "shared_preload_libraries", value = "pg_stat_statements", apply_method = "pending-reboot" }
  ]

  backup_retention_period = 14
  backup_window           = "02:00-03:00"
  maintenance_window      = "sun:05:00-sun:06:00"
  skip_final_snapshot     = false

  monitoring_interval                   = 60
  create_monitoring_role                = true
  performance_insights_enabled          = true
  performance_insights_retention_period = 7
  enabled_cloudwatch_logs_exports       = ["postgresql", "upgrade"]

  create_cloudwatch_alarms       = true
  alarm_cpu_threshold            = 80
  alarm_free_storage_threshold   = 10737418240
  alarm_db_connections_threshold = 300

  deletion_protection = true
  tags                = local.tags
}

##############################################################
# Read Replica (same region)
##############################################################
module "rds_postgresql_replica" {
  source = "../../"

  identifier          = "${local.name}-replica"
  replicate_source_db = module.rds_postgresql.db_instance_arn

  engine         = "postgres"
  engine_version = "15.5"
  family         = "postgres15"
  instance_class = "db.r7g.large"

  # Storage inherits from source - still set storage_type
  storage_type      = "gp3"
  storage_encrypted = true

  # No credentials needed for read replica
  create_random_password            = false
  store_password_in_secrets_manager = false

  # Share the same subnet group
  create_db_subnet_group = false
  db_subnet_group_name   = module.rds_postgresql.db_subnet_group_id

  vpc_id                 = data.aws_vpc.selected.id
  create_security_group  = false
  vpc_security_group_ids = [module.rds_postgresql.security_group_id]

  # No backups on replica
  backup_retention_period = 0
  skip_final_snapshot     = true

  monitoring_interval          = 60
  create_monitoring_role       = false
  monitoring_role_arn          = module.rds_postgresql.enhanced_monitoring_role_arn
  performance_insights_enabled = true

  create_cloudwatch_alarms = false
  deletion_protection      = true

  tags = merge(local.tags, { Role = "read-replica" })
}

output "primary_endpoint" {
  value = module.rds_postgresql.db_instance_endpoint
}

output "replica_endpoint" {
  value = module.rds_postgresql_replica.db_instance_endpoint
}
