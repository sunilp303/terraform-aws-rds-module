##############################################################
# Example: RDS MySQL Multi-AZ Instance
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
  name        = "mysql-prod"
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

module "rds_mysql" {
  source = "../../"

  identifier = local.name

  # Engine
  engine               = "mysql"
  engine_version       = "8.0.35"
  family               = "mysql8.0"
  major_engine_version = "8.0"

  # Instance
  instance_class = "db.r7g.large"
  multi_az       = true

  # Storage - gp3 with provisioned IOPS
  allocated_storage     = 100
  max_allocated_storage = 500
  storage_type          = "gp3"
  iops                  = 3000
  storage_throughput    = 125
  storage_encrypted     = true

  # Credentials
  db_name                           = "appdb"
  username                          = "dbadmin"
  create_random_password            = true
  store_password_in_secrets_manager = true

  # Networking
  vpc_id     = data.aws_vpc.selected.id
  subnet_ids = data.aws_subnets.private.ids

  create_security_group = true
  security_group_ingress_rules = [
    {
      from_port   = 3306
      to_port     = 3306
      protocol    = "tcp"
      cidr_ipv4   = data.aws_vpc.selected.cidr_block
      description = "MySQL from within VPC"
    }
  ]

  # Parameters
  parameters = [
    { name = "slow_query_log", value = "1" },
    { name = "long_query_time", value = "2" },
    { name = "innodb_buffer_pool_size", value = "{DBInstanceClassMemory*3/4}", apply_method = "pending-reboot" }
  ]

  # Option group (enable Audit plugin)
  create_db_option_group = true
  options = [
    {
      option_name = "MARIADB_AUDIT_PLUGIN"
      option_settings = [
        { name = "SERVER_AUDIT_EVENTS", value = "CONNECT,QUERY" },
        { name = "SERVER_AUDIT_FILE_ROTATIONS", value = "37" }
      ]
    }
  ]

  # Backup
  backup_retention_period  = 14
  backup_window            = "02:00-03:00"
  maintenance_window       = "sun:05:00-sun:06:00"
  skip_final_snapshot      = false
  delete_automated_backups = false

  # Monitoring
  monitoring_interval                   = 60
  create_monitoring_role                = true
  performance_insights_enabled          = true
  performance_insights_retention_period = 7
  enabled_cloudwatch_logs_exports       = ["audit", "error", "general", "slowquery"]

  # Alarms
  create_cloudwatch_alarms       = true
  alarm_cpu_threshold            = 75
  alarm_free_storage_threshold   = 10737418240 # 10 GiB
  alarm_db_connections_threshold = 500

  auto_minor_version_upgrade  = true
  allow_major_version_upgrade = false
  deletion_protection         = true

  tags = local.tags
}

output "db_endpoint" {
  value = module.rds_mysql.db_instance_endpoint
}

output "secret_arn" {
  value = module.rds_mysql.secret_arn
}
