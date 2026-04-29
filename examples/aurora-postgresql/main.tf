##############################################################
# Example: Aurora PostgreSQL Cluster (Serverless v2)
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
  name        = "aurora-pg"
  environment = "prod"
  region      = "us-east-1"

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

data "aws_sns_topic" "alerts" {
  name = "rds-alerts"
}

module "aurora_postgresql" {
  source = "../../" # or "github.com/sunilp303/terraform-aws-rds-module"

  identifier = local.name

  # Engine
  engine         = "aurora-postgresql"
  engine_version = "15.5"
  engine_mode    = "provisioned"
  family         = "aurora-postgresql15"

  # Serverless v2 scaling
  serverlessv2_scaling_configuration = {
    min_capacity = 0.5
    max_capacity = 32
  }

  # Instance class for serverless v2 must be db.serverless
  instance_class = "db.serverless"

  # Cluster instances: 1 writer + 1 reader in different AZs
  cluster_instances = {
    "writer" = {
      promotion_tier    = 0
      availability_zone = "${local.region}a"
    }
    "reader-1" = {
      promotion_tier    = 1
      availability_zone = "${local.region}b"
    }
  }

  # Credentials (stored in Secrets Manager)
  db_name                           = "appdb"
  username                          = "dbadmin"
  create_random_password            = true
  store_password_in_secrets_manager = true

  # Storage
  storage_encrypted   = true
  aurora_storage_type = null # set to "aurora-iopt1" for I/O optimized

  # Networking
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

  # Backup
  backup_retention_period = 14
  backup_window           = "02:00-03:00"
  maintenance_window      = "sun:05:00-sun:06:00"
  skip_final_snapshot     = false

  # Monitoring
  monitoring_interval                   = 60
  create_monitoring_role                = true
  performance_insights_enabled          = true
  performance_insights_retention_period = 7
  enabled_cloudwatch_logs_exports       = ["postgresql"]

  # Parameters
  parameters = [
    { name = "log_connections", value = "1" },
    { name = "log_disconnections", value = "1" },
    { name = "log_min_duration_statement", value = "1000" }
  ]

  # CloudWatch Alarms
  create_cloudwatch_alarms        = true
  alarm_cpu_threshold             = 80
  alarm_freeable_memory_threshold = 268435456 # 256 MiB
  alarm_db_connections_threshold  = 200
  alarm_actions                   = [data.aws_sns_topic.alerts.arn]

  deletion_protection = true

  tags = local.tags
}

output "cluster_endpoint" {
  value = module.aurora_postgresql.cluster_endpoint
}

output "cluster_reader_endpoint" {
  value = module.aurora_postgresql.cluster_reader_endpoint
}

output "secret_arn" {
  value = module.aurora_postgresql.secret_arn
}
