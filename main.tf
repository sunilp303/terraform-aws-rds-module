##############################################################
# Local values
##############################################################
locals {
  is_aurora   = can(regex("^aurora", var.engine))
  is_replica  = var.replicate_source_db != null
  port        = var.port != null ? var.port : local.default_port
  default_port = lookup({
    "mysql"         = 3306
    "mariadb"       = 3306
    "aurora"        = 3306
    "aurora-mysql"  = 3306
    "postgres"      = 5432
    "aurora-postgresql" = 5432
    "oracle-ee"     = 1521
    "oracle-se2"    = 1521
    "sqlserver-ex"  = 1433
    "sqlserver-web" = 1433
    "sqlserver-se"  = 1433
    "sqlserver-ee"  = 1433
  }, var.engine, 5432)
}

##############################################################
# Random password (optional)
##############################################################
resource "random_password" "master" {
  count = var.create_random_password && var.manage_master_user_password == false ? 1 : 0

  length           = var.random_password_length
  special          = true
  override_special = "!#$%&*()-_=+[]{}<>:?"
}

##############################################################
# DB Subnet Group
##############################################################
resource "aws_db_subnet_group" "this" {
  count = var.create_db_subnet_group ? 1 : 0

  name        = var.db_subnet_group_name != null ? var.db_subnet_group_name : "${var.identifier}-subnet-group"
  description = "Subnet group for ${var.identifier}"
  subnet_ids  = var.subnet_ids

  tags = merge(var.tags, { Name = "${var.identifier}-subnet-group" })
}

##############################################################
# DB Parameter Group
##############################################################
resource "aws_db_parameter_group" "this" {
  count = var.create_db_parameter_group && !local.is_aurora ? 1 : 0

  name        = var.db_parameter_group_name != null ? var.db_parameter_group_name : "${var.identifier}-pg"
  family      = var.family
  description = "Parameter group for ${var.identifier}"

  dynamic "parameter" {
    for_each = var.parameters
    content {
      name         = parameter.value.name
      value        = parameter.value.value
      apply_method = try(parameter.value.apply_method, "immediate")
    }
  }

  tags = merge(var.tags, { Name = "${var.identifier}-pg" })

  lifecycle {
    create_before_destroy = true
  }
}

##############################################################
# DB Option Group (MySQL / Oracle / SQL Server)
##############################################################
resource "aws_db_option_group" "this" {
  count = var.create_db_option_group && !local.is_aurora ? 1 : 0

  name                     = var.db_option_group_name != null ? var.db_option_group_name : "${var.identifier}-og"
  option_group_description = "Option group for ${var.identifier}"
  engine_name              = var.engine
  major_engine_version     = var.major_engine_version

  dynamic "option" {
    for_each = var.options
    content {
      option_name = option.value.option_name

      dynamic "option_settings" {
        for_each = try(option.value.option_settings, [])
        content {
          name  = option_settings.value.name
          value = option_settings.value.value
        }
      }
    }
  }

  tags = merge(var.tags, { Name = "${var.identifier}-og" })

  lifecycle {
    create_before_destroy = true
  }
}

##############################################################
# RDS Instance (non-Aurora)
##############################################################
resource "aws_db_instance" "this" {
  count = var.create_db_instance && !local.is_aurora ? 1 : 0

  identifier     = var.identifier
  engine         = local.is_replica ? null : var.engine
  engine_version = local.is_replica ? null : var.engine_version
  instance_class = var.instance_class

  # Storage
  allocated_storage     = local.is_replica ? null : var.allocated_storage
  max_allocated_storage = var.max_allocated_storage
  storage_type          = var.storage_type
  storage_encrypted     = var.storage_encrypted
  kms_key_id            = var.kms_key_id
  iops                  = var.iops
  storage_throughput    = var.storage_throughput

  # Credentials
  db_name  = var.db_name
  username = local.is_replica ? null : var.username
  password = local.is_replica ? null : (
    var.manage_master_user_password ? null : (
      var.create_random_password ? random_password.master[0].result : var.password
    )
  )
  manage_master_user_password = var.manage_master_user_password
  port                        = local.port

  # Network
  db_subnet_group_name   = var.create_db_subnet_group ? aws_db_subnet_group.this[0].name : var.db_subnet_group_name
  vpc_security_group_ids = concat(
    var.create_security_group ? [aws_security_group.this[0].id] : [],
    var.vpc_security_group_ids
  )
  publicly_accessible = var.publicly_accessible
  availability_zone   = var.availability_zone
  multi_az            = var.multi_az
  network_type        = var.network_type

  # Parameter / Option group
  parameter_group_name = var.create_db_parameter_group ? aws_db_parameter_group.this[0].name : var.parameter_group_name
  option_group_name    = var.create_db_option_group ? aws_db_option_group.this[0].name : var.option_group_name

  # Backup
  backup_retention_period   = var.backup_retention_period
  backup_window             = var.backup_window
  copy_tags_to_snapshot     = var.copy_tags_to_snapshot
  skip_final_snapshot       = var.skip_final_snapshot
  final_snapshot_identifier = var.skip_final_snapshot ? null : "${var.identifier}-final-snapshot"
  delete_automated_backups  = var.delete_automated_backups

  # Maintenance
  maintenance_window          = var.maintenance_window
  auto_minor_version_upgrade  = var.auto_minor_version_upgrade
  allow_major_version_upgrade = var.allow_major_version_upgrade
  apply_immediately           = var.apply_immediately

  # Monitoring
  monitoring_interval = var.monitoring_interval
  monitoring_role_arn = var.monitoring_interval > 0 ? (
    var.create_monitoring_role ? aws_iam_role.rds_enhanced_monitoring[0].arn : var.monitoring_role_arn
  ) : null
  performance_insights_enabled          = var.performance_insights_enabled
  performance_insights_kms_key_id       = var.performance_insights_kms_key_id
  performance_insights_retention_period = var.performance_insights_retention_period
  enabled_cloudwatch_logs_exports       = var.enabled_cloudwatch_logs_exports

  # Deletion protection
  deletion_protection = var.deletion_protection

  # Read replica
  replicate_source_db = var.replicate_source_db

  # Restore from snapshot
  snapshot_identifier = var.snapshot_identifier

  # Miscellaneous
  ca_cert_identifier        = var.ca_cert_identifier
  character_set_name        = var.character_set_name
  license_model             = var.license_model
  timezone                  = var.timezone
  iam_database_authentication_enabled = var.iam_database_authentication_enabled

  tags = merge(var.tags, { Name = var.identifier })

  timeouts {
    create = lookup(var.timeouts, "create", "40m")
    update = lookup(var.timeouts, "update", "80m")
    delete = lookup(var.timeouts, "delete", "60m")
  }

  lifecycle {
    ignore_changes = [password, snapshot_identifier]
  }

  depends_on = [aws_iam_role_policy_attachment.rds_enhanced_monitoring]
}

##############################################################
# Aurora Cluster Parameter Group
##############################################################
resource "aws_rds_cluster_parameter_group" "this" {
  count = var.create_db_parameter_group && local.is_aurora ? 1 : 0

  name        = var.db_parameter_group_name != null ? var.db_parameter_group_name : "${var.identifier}-cluster-pg"
  family      = var.family
  description = "Cluster parameter group for ${var.identifier}"

  dynamic "parameter" {
    for_each = var.parameters
    content {
      name         = parameter.value.name
      value        = parameter.value.value
      apply_method = try(parameter.value.apply_method, "immediate")
    }
  }

  tags = merge(var.tags, { Name = "${var.identifier}-cluster-pg" })

  lifecycle {
    create_before_destroy = true
  }
}

resource "aws_db_parameter_group" "aurora_instance" {
  count = var.create_db_parameter_group && local.is_aurora ? 1 : 0

  name        = "${var.identifier}-instance-pg"
  family      = var.family
  description = "Instance parameter group for ${var.identifier}"

  dynamic "parameter" {
    for_each = var.instance_parameters
    content {
      name         = parameter.value.name
      value        = parameter.value.value
      apply_method = try(parameter.value.apply_method, "immediate")
    }
  }

  tags = merge(var.tags, { Name = "${var.identifier}-instance-pg" })

  lifecycle {
    create_before_destroy = true
  }
}

##############################################################
# Aurora Cluster
##############################################################
resource "aws_rds_cluster" "this" {
  count = var.create_db_instance && local.is_aurora ? 1 : 0

  cluster_identifier     = var.identifier
  engine                 = var.engine
  engine_version         = var.engine_version
  engine_mode            = var.engine_mode
  port                   = local.port
  database_name          = var.db_name
  master_username        = var.username
  master_password = var.manage_master_user_password ? null : (
    var.create_random_password ? random_password.master[0].result : var.password
  )
  manage_master_user_password = var.manage_master_user_password

  db_subnet_group_name   = var.create_db_subnet_group ? aws_db_subnet_group.this[0].name : var.db_subnet_group_name
  vpc_security_group_ids = concat(
    var.create_security_group ? [aws_security_group.this[0].id] : [],
    var.vpc_security_group_ids
  )

  db_cluster_parameter_group_name = var.create_db_parameter_group ? aws_rds_cluster_parameter_group.this[0].name : var.cluster_parameter_group_name

  availability_zones             = var.availability_zones
  storage_encrypted              = var.storage_encrypted
  kms_key_id                     = var.kms_key_id
  storage_type                   = var.aurora_storage_type
  allocated_storage              = var.engine_mode == "provisioned" ? null : var.allocated_storage
  iops                           = var.iops

  backup_retention_period      = var.backup_retention_period
  preferred_backup_window      = var.backup_window
  copy_tags_to_snapshot        = var.copy_tags_to_snapshot
  skip_final_snapshot          = var.skip_final_snapshot
  final_snapshot_identifier    = var.skip_final_snapshot ? null : "${var.identifier}-final-snapshot"
  snapshot_identifier          = var.snapshot_identifier
  preferred_maintenance_window = var.maintenance_window
  apply_immediately            = var.apply_immediately

  enabled_cloudwatch_logs_exports = var.enabled_cloudwatch_logs_exports

  deletion_protection          = var.deletion_protection
  allow_major_version_upgrade  = var.allow_major_version_upgrade
  iam_database_authentication_enabled = var.iam_database_authentication_enabled
  iam_roles                    = var.iam_roles

  dynamic "serverlessv2_scaling_configuration" {
    for_each = var.serverlessv2_scaling_configuration != null ? [var.serverlessv2_scaling_configuration] : []
    content {
      max_capacity = serverlessv2_scaling_configuration.value.max_capacity
      min_capacity = serverlessv2_scaling_configuration.value.min_capacity
    }
  }

  dynamic "scaling_configuration" {
    for_each = var.engine_mode == "serverless" && var.scaling_configuration != null ? [var.scaling_configuration] : []
    content {
      auto_pause               = try(scaling_configuration.value.auto_pause, true)
      max_capacity             = try(scaling_configuration.value.max_capacity, 16)
      min_capacity             = try(scaling_configuration.value.min_capacity, 1)
      seconds_until_auto_pause = try(scaling_configuration.value.seconds_until_auto_pause, 300)
      timeout_action           = try(scaling_configuration.value.timeout_action, "RollbackCapacityChange")
    }
  }

  tags = merge(var.tags, { Name = var.identifier })

  lifecycle {
    ignore_changes = [master_password, snapshot_identifier, availability_zones]
  }
}

##############################################################
# Aurora Cluster Instances
##############################################################
resource "aws_rds_cluster_instance" "this" {
  for_each = var.create_db_instance && local.is_aurora ? var.cluster_instances : {}

  identifier         = "${var.identifier}-${each.key}"
  cluster_identifier = aws_rds_cluster.this[0].id
  engine             = var.engine
  engine_version     = var.engine_version
  instance_class     = try(each.value.instance_class, var.instance_class)

  db_subnet_group_name    = var.create_db_subnet_group ? aws_db_subnet_group.this[0].name : var.db_subnet_group_name
  db_parameter_group_name = var.create_db_parameter_group ? aws_db_parameter_group.aurora_instance[0].name : var.parameter_group_name

  publicly_accessible        = var.publicly_accessible
  auto_minor_version_upgrade = var.auto_minor_version_upgrade
  apply_immediately          = var.apply_immediately
  availability_zone          = try(each.value.availability_zone, null)
  promotion_tier             = try(each.value.promotion_tier, 0)

  monitoring_interval = var.monitoring_interval
  monitoring_role_arn = var.monitoring_interval > 0 ? (
    var.create_monitoring_role ? aws_iam_role.rds_enhanced_monitoring[0].arn : var.monitoring_role_arn
  ) : null

  performance_insights_enabled          = var.performance_insights_enabled
  performance_insights_kms_key_id       = var.performance_insights_kms_key_id
  performance_insights_retention_period = var.performance_insights_retention_period

  tags = merge(var.tags, { Name = "${var.identifier}-${each.key}" })

  depends_on = [aws_iam_role_policy_attachment.rds_enhanced_monitoring]
}

##############################################################
# Secrets Manager — store master password
##############################################################
resource "aws_secretsmanager_secret" "master_password" {
  count = var.create_random_password && var.store_password_in_secrets_manager ? 1 : 0

  name        = var.secret_name != null ? var.secret_name : "${var.identifier}/master-password"
  description = "Master password for RDS ${var.identifier}"
  kms_key_id  = var.secret_kms_key_id

  tags = merge(var.tags, { Name = "${var.identifier}-master-secret" })
}

resource "aws_secretsmanager_secret_version" "master_password" {
  count = var.create_random_password && var.store_password_in_secrets_manager ? 1 : 0

  secret_id = aws_secretsmanager_secret.master_password[0].id
  secret_string = jsonencode({
    username = var.username
    password = random_password.master[0].result
    engine   = var.engine
    host     = local.is_aurora ? aws_rds_cluster.this[0].endpoint : aws_db_instance.this[0].address
    port     = local.port
    dbname   = var.db_name
  })
}

##############################################################
# CloudWatch Alarms
##############################################################
resource "aws_cloudwatch_metric_alarm" "cpu" {
  count = var.create_cloudwatch_alarms ? 1 : 0

  alarm_name          = "${var.identifier}-cpu-utilization"
  comparison_operator = "GreaterThanThreshold"
  evaluation_periods  = 2
  metric_name         = "CPUUtilization"
  namespace           = "AWS/RDS"
  period              = 300
  statistic           = "Average"
  threshold           = var.alarm_cpu_threshold
  alarm_description   = "CPU utilization on ${var.identifier} exceeded ${var.alarm_cpu_threshold}%"
  alarm_actions       = var.alarm_actions
  ok_actions          = var.ok_actions

  dimensions = {
    DBInstanceIdentifier = local.is_aurora ? null : var.identifier
    DBClusterIdentifier  = local.is_aurora ? var.identifier : null
  }

  tags = merge(var.tags, { Name = "${var.identifier}-cpu-alarm" })
}

resource "aws_cloudwatch_metric_alarm" "free_storage" {
  count = var.create_cloudwatch_alarms && !local.is_aurora ? 1 : 0

  alarm_name          = "${var.identifier}-free-storage"
  comparison_operator = "LessThanThreshold"
  evaluation_periods  = 2
  metric_name         = "FreeStorageSpace"
  namespace           = "AWS/RDS"
  period              = 300
  statistic           = "Average"
  threshold           = var.alarm_free_storage_threshold
  alarm_description   = "Free storage on ${var.identifier} is below ${var.alarm_free_storage_threshold} bytes"
  alarm_actions       = var.alarm_actions
  ok_actions          = var.ok_actions

  dimensions = {
    DBInstanceIdentifier = var.identifier
  }

  tags = merge(var.tags, { Name = "${var.identifier}-free-storage-alarm" })
}

resource "aws_cloudwatch_metric_alarm" "freeable_memory" {
  count = var.create_cloudwatch_alarms ? 1 : 0

  alarm_name          = "${var.identifier}-freeable-memory"
  comparison_operator = "LessThanThreshold"
  evaluation_periods  = 2
  metric_name         = "FreeableMemory"
  namespace           = "AWS/RDS"
  period              = 300
  statistic           = "Average"
  threshold           = var.alarm_freeable_memory_threshold
  alarm_description   = "Freeable memory on ${var.identifier} is below threshold"
  alarm_actions       = var.alarm_actions
  ok_actions          = var.ok_actions

  dimensions = {
    DBInstanceIdentifier = local.is_aurora ? null : var.identifier
    DBClusterIdentifier  = local.is_aurora ? var.identifier : null
  }

  tags = merge(var.tags, { Name = "${var.identifier}-memory-alarm" })
}

resource "aws_cloudwatch_metric_alarm" "database_connections" {
  count = var.create_cloudwatch_alarms ? 1 : 0

  alarm_name          = "${var.identifier}-db-connections"
  comparison_operator = "GreaterThanThreshold"
  evaluation_periods  = 2
  metric_name         = "DatabaseConnections"
  namespace           = "AWS/RDS"
  period              = 300
  statistic           = "Average"
  threshold           = var.alarm_db_connections_threshold
  alarm_description   = "DB connections on ${var.identifier} exceeded threshold"
  alarm_actions       = var.alarm_actions
  ok_actions          = var.ok_actions

  dimensions = {
    DBInstanceIdentifier = local.is_aurora ? null : var.identifier
    DBClusterIdentifier  = local.is_aurora ? var.identifier : null
  }

  tags = merge(var.tags, { Name = "${var.identifier}-connections-alarm" })
}
