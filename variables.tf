##############################################################
# General
##############################################################
variable "tags" {
  description = "Map of tags to assign to all resources"
  type        = map(string)
  default     = {}
}

variable "identifier" {
  description = "Unique identifier for the RDS instance or Aurora cluster"
  type        = string
}

##############################################################
# Engine
##############################################################
variable "engine" {
  description = "Database engine: mysql, postgres, aurora, aurora-mysql, aurora-postgresql, mariadb, oracle-ee, sqlserver-se"
  type        = string
}

variable "engine_version" {
  description = "Engine version (e.g., 15.5, 8.0.35)"
  type        = string
}

variable "engine_mode" {
  description = "Aurora engine mode: provisioned or serverless (v1)"
  type        = string
  default     = "provisioned"
}

variable "major_engine_version" {
  description = "Major engine version for DB option group (MySQL/Oracle/SQL Server)"
  type        = string
  default     = null
}

##############################################################
# Instance
##############################################################
variable "create_db_instance" {
  description = "Whether to create the DB instance or Aurora cluster"
  type        = bool
  default     = true
}

variable "instance_class" {
  description = "DB instance class (e.g., db.t3.micro, db.r7g.large)"
  type        = string
  default     = "db.t3.micro"
}

variable "availability_zone" {
  description = "AZ for the single-AZ RDS instance"
  type        = string
  default     = null
}

variable "availability_zones" {
  description = "List of AZs for Multi-AZ Aurora cluster"
  type        = list(string)
  default     = null
}

variable "multi_az" {
  description = "Enable Multi-AZ for the RDS instance (non-Aurora)"
  type        = bool
  default     = false
}

variable "port" {
  description = "Database port. Defaults to engine default (5432/3306/1521/1433)"
  type        = number
  default     = null
}

variable "publicly_accessible" {
  description = "Whether the DB is publicly accessible"
  type        = bool
  default     = false
}

variable "network_type" {
  description = "Network type: IPV4 or DUAL"
  type        = string
  default     = "IPV4"
}

variable "ca_cert_identifier" {
  description = "CA certificate identifier (e.g., rds-ca-rsa2048-g1)"
  type        = string
  default     = null
}

##############################################################
# Storage
##############################################################
variable "allocated_storage" {
  description = "Initial storage allocation in GiB (non-Aurora)"
  type        = number
  default     = 20
}

variable "max_allocated_storage" {
  description = "Maximum storage for autoscaling in GiB (0 = disabled)"
  type        = number
  default     = 100
}

variable "storage_type" {
  description = "Storage type: gp2, gp3, io1, io2"
  type        = string
  default     = "gp3"
}

variable "storage_encrypted" {
  description = "Enable storage encryption"
  type        = bool
  default     = true
}

variable "kms_key_id" {
  description = "KMS key ARN for storage encryption"
  type        = string
  default     = null
}

variable "iops" {
  description = "Provisioned IOPS for io1/io2/gp3 storage"
  type        = number
  default     = null
}

variable "storage_throughput" {
  description = "Storage throughput in MiBps (gp3 only)"
  type        = number
  default     = null
}

variable "aurora_storage_type" {
  description = "Aurora storage type: aurora-iopt1 (I/O optimized) or null (default)"
  type        = string
  default     = null
}

##############################################################
# Credentials
##############################################################
variable "db_name" {
  description = "Name of the initial database to create"
  type        = string
  default     = null
}

variable "username" {
  description = "Master username"
  type        = string
  default     = "admin"
}

variable "password" {
  description = "Master password. Ignored if create_random_password or manage_master_user_password is true"
  type        = string
  default     = null
  sensitive   = true
}

variable "create_random_password" {
  description = "Generate a random master password"
  type        = bool
  default     = true
}

variable "random_password_length" {
  description = "Length of the generated random password"
  type        = number
  default     = 32
}

variable "manage_master_user_password" {
  description = "Use RDS-managed master user password via Secrets Manager (RDS native integration)"
  type        = bool
  default     = false
}

variable "store_password_in_secrets_manager" {
  description = "Store the random password in AWS Secrets Manager"
  type        = bool
  default     = true
}

variable "secret_name" {
  description = "Secrets Manager secret name. Defaults to <identifier>/master-password"
  type        = string
  default     = null
}

variable "secret_kms_key_id" {
  description = "KMS key ARN to encrypt the Secrets Manager secret"
  type        = string
  default     = null
}

##############################################################
# Networking
##############################################################
variable "vpc_id" {
  description = "VPC ID for the security group"
  type        = string
  default     = null
}

variable "subnet_ids" {
  description = "Subnet IDs for the DB subnet group"
  type        = list(string)
  default     = []
}

variable "vpc_security_group_ids" {
  description = "Additional security group IDs to attach to the DB instance"
  type        = list(string)
  default     = []
}

variable "create_security_group" {
  description = "Create a dedicated security group for the DB"
  type        = bool
  default     = true
}

variable "security_group_name" {
  description = "Name of the security group. Defaults to <identifier>-rds-sg"
  type        = string
  default     = null
}

variable "security_group_ingress_rules" {
  description = "List of ingress rule objects for the RDS security group"
  type        = list(any)
  default     = []
}

variable "security_group_egress_rules" {
  description = "List of egress rule objects for the RDS security group"
  type        = list(any)
  default = [
    {
      from_port   = 0
      to_port     = 0
      protocol    = "-1"
      cidr_ipv4   = "0.0.0.0/0"
      description = "Allow all outbound"
    }
  ]
}

##############################################################
# Subnet Group
##############################################################
variable "create_db_subnet_group" {
  description = "Create a DB subnet group"
  type        = bool
  default     = true
}

variable "db_subnet_group_name" {
  description = "Name of the DB subnet group"
  type        = string
  default     = null
}

##############################################################
# Parameter & Option Groups
##############################################################
variable "create_db_parameter_group" {
  description = "Create a DB / cluster parameter group"
  type        = bool
  default     = true
}

variable "family" {
  description = "DB parameter group family (e.g., postgres15, mysql8.0, aurora-postgresql15)"
  type        = string
  default     = null
}

variable "db_parameter_group_name" {
  description = "Name of the parameter group. Defaults to <identifier>-pg"
  type        = string
  default     = null
}

variable "cluster_parameter_group_name" {
  description = "Existing Aurora cluster parameter group name"
  type        = string
  default     = null
}

variable "parameter_group_name" {
  description = "Existing DB instance parameter group name"
  type        = string
  default     = null
}

variable "parameters" {
  description = "List of DB parameters: { name, value, apply_method }"
  type        = list(map(string))
  default     = []
}

variable "instance_parameters" {
  description = "Aurora instance-level parameter overrides: { name, value, apply_method }"
  type        = list(map(string))
  default     = []
}

variable "create_db_option_group" {
  description = "Create a DB option group (MySQL, Oracle, SQL Server only)"
  type        = bool
  default     = false
}

variable "db_option_group_name" {
  description = "Name of the option group"
  type        = string
  default     = null
}

variable "option_group_name" {
  description = "Existing DB option group name"
  type        = string
  default     = null
}

variable "options" {
  description = "List of DB option group options"
  type        = any
  default     = []
}

##############################################################
# Backup & Maintenance
##############################################################
variable "backup_retention_period" {
  description = "Number of days to retain automated backups (0 = disabled)"
  type        = number
  default     = 7
}

variable "backup_window" {
  description = "Preferred backup window (UTC): hh24:mi-hh24:mi"
  type        = string
  default     = "03:00-04:00"
}

variable "maintenance_window" {
  description = "Preferred maintenance window: ddd:hh24:mi-ddd:hh24:mi"
  type        = string
  default     = "sun:04:00-sun:05:00"
}

variable "copy_tags_to_snapshot" {
  description = "Copy tags to DB snapshots"
  type        = bool
  default     = true
}

variable "skip_final_snapshot" {
  description = "Skip final snapshot on destroy"
  type        = bool
  default     = false
}

variable "delete_automated_backups" {
  description = "Delete automated backups on instance deletion"
  type        = bool
  default     = true
}

variable "snapshot_identifier" {
  description = "Restore from an existing snapshot ARN or ID"
  type        = string
  default     = null
}

variable "apply_immediately" {
  description = "Apply changes immediately or during next maintenance window"
  type        = bool
  default     = false
}

variable "auto_minor_version_upgrade" {
  description = "Enable automatic minor version upgrades"
  type        = bool
  default     = true
}

variable "allow_major_version_upgrade" {
  description = "Allow major version upgrades"
  type        = bool
  default     = false
}

##############################################################
# Monitoring
##############################################################
variable "monitoring_interval" {
  description = "Enhanced Monitoring interval in seconds (0, 1, 5, 10, 15, 30, 60)"
  type        = number
  default     = 60
}

variable "monitoring_role_arn" {
  description = "ARN of an existing IAM role for Enhanced Monitoring"
  type        = string
  default     = null
}

variable "create_monitoring_role" {
  description = "Create an IAM role for Enhanced Monitoring"
  type        = bool
  default     = true
}

variable "monitoring_role_name" {
  description = "Name for the Enhanced Monitoring IAM role"
  type        = string
  default     = null
}

variable "performance_insights_enabled" {
  description = "Enable Performance Insights"
  type        = bool
  default     = true
}

variable "performance_insights_kms_key_id" {
  description = "KMS key ARN for Performance Insights encryption"
  type        = string
  default     = null
}

variable "performance_insights_retention_period" {
  description = "Days to retain Performance Insights data (7 or 731)"
  type        = number
  default     = 7
}

variable "enabled_cloudwatch_logs_exports" {
  description = "Log types to export to CloudWatch (e.g., postgresql, upgrade, audit, error, general, slowquery)"
  type        = list(string)
  default     = []
}

##############################################################
# CloudWatch Alarms
##############################################################
variable "create_cloudwatch_alarms" {
  description = "Create standard CloudWatch metric alarms"
  type        = bool
  default     = true
}

variable "alarm_cpu_threshold" {
  description = "CPU utilization alarm threshold (%)"
  type        = number
  default     = 80
}

variable "alarm_free_storage_threshold" {
  description = "Free storage space alarm threshold (bytes). Default: 5 GiB"
  type        = number
  default     = 5368709120
}

variable "alarm_freeable_memory_threshold" {
  description = "Freeable memory alarm threshold (bytes). Default: 256 MiB"
  type        = number
  default     = 268435456
}

variable "alarm_db_connections_threshold" {
  description = "Database connections alarm threshold"
  type        = number
  default     = 100
}

variable "alarm_actions" {
  description = "List of ARNs to notify when alarms go into ALARM state"
  type        = list(string)
  default     = []
}

variable "ok_actions" {
  description = "List of ARNs to notify when alarms return to OK state"
  type        = list(string)
  default     = []
}

##############################################################
# Read Replicas
##############################################################
variable "replicate_source_db" {
  description = "ARN or identifier of the source DB to replicate"
  type        = string
  default     = null
}

##############################################################
# Miscellaneous
##############################################################
variable "deletion_protection" {
  description = "Enable deletion protection on the DB"
  type        = bool
  default     = true
}

variable "iam_database_authentication_enabled" {
  description = "Enable IAM database authentication"
  type        = bool
  default     = false
}

variable "character_set_name" {
  description = "Character set name for Oracle instances"
  type        = string
  default     = null
}

variable "license_model" {
  description = "License model: license-included, bring-your-own-license, general-public-license"
  type        = string
  default     = null
}

variable "timezone" {
  description = "Time zone for SQL Server instances"
  type        = string
  default     = null
}

variable "timeouts" {
  description = "Timeout overrides: create, update, delete"
  type        = map(string)
  default     = {}
}

##############################################################
# Aurora-specific
##############################################################
variable "cluster_instances" {
  description = "Map of Aurora cluster instance definitions (key = suffix, value = instance config)"
  type        = any
  default = {
    "1" = {}
  }
}

variable "serverlessv2_scaling_configuration" {
  description = "Aurora Serverless v2 scaling configuration: { min_capacity, max_capacity } (ACUs)"
  type        = object({ min_capacity = number, max_capacity = number })
  default     = null
}

variable "scaling_configuration" {
  description = "Aurora Serverless v1 scaling configuration block"
  type        = any
  default     = null
}

variable "iam_roles" {
  description = "List of IAM role ARNs to associate with the Aurora cluster"
  type        = list(string)
  default     = null
}

##############################################################
# IAM Auth Policy
##############################################################
variable "create_iam_auth_policy" {
  description = "Create an IAM policy for RDS IAM authentication"
  type        = bool
  default     = false
}

variable "iam_auth_db_user" {
  description = "DB user name for the IAM auth policy resource"
  type        = string
  default     = "iam_user"
}
