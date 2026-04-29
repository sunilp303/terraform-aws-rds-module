##############################################################
# RDS Instance Outputs (non-Aurora)
##############################################################
output "db_instance_identifier" {
  description = "RDS instance identifier"
  value       = try(aws_db_instance.this[0].identifier, null)
}

output "db_instance_arn" {
  description = "RDS instance ARN"
  value       = try(aws_db_instance.this[0].arn, null)
}

output "db_instance_address" {
  description = "RDS instance hostname"
  value       = try(aws_db_instance.this[0].address, null)
}

output "db_instance_endpoint" {
  description = "RDS instance connection endpoint (host:port)"
  value       = try(aws_db_instance.this[0].endpoint, null)
}

output "db_instance_port" {
  description = "RDS instance port"
  value       = try(aws_db_instance.this[0].port, null)
}

output "db_instance_name" {
  description = "Name of the initial database"
  value       = try(aws_db_instance.this[0].db_name, null)
}

output "db_instance_username" {
  description = "Master username"
  value       = try(aws_db_instance.this[0].username, null)
  sensitive   = true
}

output "db_instance_class" {
  description = "DB instance class"
  value       = try(aws_db_instance.this[0].instance_class, null)
}

output "db_instance_engine" {
  description = "DB engine"
  value       = try(aws_db_instance.this[0].engine, null)
}

output "db_instance_engine_version" {
  description = "DB engine version"
  value       = try(aws_db_instance.this[0].engine_version_actual, null)
}

output "db_instance_status" {
  description = "RDS instance status"
  value       = try(aws_db_instance.this[0].status, null)
}

##############################################################
# Aurora Cluster Outputs
##############################################################
output "cluster_id" {
  description = "Aurora cluster ID"
  value       = try(aws_rds_cluster.this[0].id, null)
}

output "cluster_arn" {
  description = "Aurora cluster ARN"
  value       = try(aws_rds_cluster.this[0].arn, null)
}

output "cluster_endpoint" {
  description = "Aurora cluster writer endpoint"
  value       = try(aws_rds_cluster.this[0].endpoint, null)
}

output "cluster_reader_endpoint" {
  description = "Aurora cluster reader endpoint"
  value       = try(aws_rds_cluster.this[0].reader_endpoint, null)
}

output "cluster_port" {
  description = "Aurora cluster port"
  value       = try(aws_rds_cluster.this[0].port, null)
}

output "cluster_database_name" {
  description = "Aurora cluster initial database name"
  value       = try(aws_rds_cluster.this[0].database_name, null)
}

output "cluster_master_username" {
  description = "Aurora cluster master username"
  value       = try(aws_rds_cluster.this[0].master_username, null)
  sensitive   = true
}

output "cluster_engine_version" {
  description = "Aurora cluster engine version"
  value       = try(aws_rds_cluster.this[0].engine_version_actual, null)
}

output "cluster_members" {
  description = "List of cluster instance IDs"
  value       = try(aws_rds_cluster.this[0].cluster_members, null)
}

##############################################################
# Subnet Group Outputs
##############################################################
output "db_subnet_group_id" {
  description = "DB subnet group ID"
  value       = try(aws_db_subnet_group.this[0].id, null)
}

output "db_subnet_group_arn" {
  description = "DB subnet group ARN"
  value       = try(aws_db_subnet_group.this[0].arn, null)
}

##############################################################
# Parameter Group Outputs
##############################################################
output "db_parameter_group_id" {
  description = "DB parameter group ID"
  value       = try(aws_db_parameter_group.this[0].id, coalesce(try(aws_db_parameter_group.aurora_instance[0].id, null), null))
}

output "db_cluster_parameter_group_id" {
  description = "Aurora cluster parameter group ID"
  value       = try(aws_rds_cluster_parameter_group.this[0].id, null)
}

##############################################################
# Security Group Outputs
##############################################################
output "security_group_id" {
  description = "RDS security group ID"
  value       = try(aws_security_group.this[0].id, null)
}

output "security_group_arn" {
  description = "RDS security group ARN"
  value       = try(aws_security_group.this[0].arn, null)
}

##############################################################
# IAM Outputs
##############################################################
output "enhanced_monitoring_role_arn" {
  description = "Enhanced Monitoring IAM role ARN"
  value       = try(aws_iam_role.rds_enhanced_monitoring[0].arn, null)
}

output "iam_auth_policy_arn" {
  description = "IAM authentication policy ARN"
  value       = try(aws_iam_policy.rds_iam_auth[0].arn, null)
}

##############################################################
# Secrets Manager Outputs
##############################################################
output "secret_arn" {
  description = "ARN of the Secrets Manager secret holding the master password"
  value       = try(aws_secretsmanager_secret.master_password[0].arn, null)
}

output "secret_name" {
  description = "Name of the Secrets Manager secret"
  value       = try(aws_secretsmanager_secret.master_password[0].name, null)
}

output "db_master_password" {
  description = "Generated master password (sensitive)"
  value       = try(random_password.master[0].result, null)
  sensitive   = true
}

##############################################################
# CloudWatch Alarm Outputs
##############################################################
output "cloudwatch_alarm_cpu_arn" {
  description = "ARN of the CPU utilization CloudWatch alarm"
  value       = try(aws_cloudwatch_metric_alarm.cpu[0].arn, null)
}

output "cloudwatch_alarm_free_storage_arn" {
  description = "ARN of the free storage space CloudWatch alarm"
  value       = try(aws_cloudwatch_metric_alarm.free_storage[0].arn, null)
}

output "cloudwatch_alarm_freeable_memory_arn" {
  description = "ARN of the freeable memory CloudWatch alarm"
  value       = try(aws_cloudwatch_metric_alarm.freeable_memory[0].arn, null)
}
