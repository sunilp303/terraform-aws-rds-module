##############################################################
# IAM — Enhanced Monitoring Role
##############################################################
data "aws_iam_policy_document" "rds_assume_role" {
  count = var.create_monitoring_role ? 1 : 0

  statement {
    effect  = "Allow"
    actions = ["sts:AssumeRole"]

    principals {
      type        = "Service"
      identifiers = ["monitoring.rds.amazonaws.com"]
    }
  }
}

resource "aws_iam_role" "rds_enhanced_monitoring" {
  count = var.create_monitoring_role ? 1 : 0

  name               = var.monitoring_role_name != null ? var.monitoring_role_name : "${var.identifier}-rds-monitoring-role"
  assume_role_policy = data.aws_iam_policy_document.rds_assume_role[0].json

  tags = merge(var.tags, { Name = "${var.identifier}-rds-monitoring-role" })
}

resource "aws_iam_role_policy_attachment" "rds_enhanced_monitoring" {
  count = var.create_monitoring_role ? 1 : 0

  role       = aws_iam_role.rds_enhanced_monitoring[0].name
  policy_arn = "arn:aws:iam::aws:policy/service-role/AmazonRDSEnhancedMonitoringRole"
}

##############################################################
# IAM — RDS Authentication Policy (optional)
##############################################################
data "aws_caller_identity" "current" {}
data "aws_region" "current" {}

resource "aws_iam_policy" "rds_iam_auth" {
  count = var.create_iam_auth_policy ? 1 : 0

  name        = "${var.identifier}-rds-iam-auth"
  description = "Allows IAM database authentication to ${var.identifier}"

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect   = "Allow"
        Action   = ["rds-db:connect"]
        Resource = [
          "arn:aws:rds-db:${data.aws_region.current.name}:${data.aws_caller_identity.current.account_id}:dbuser:*/${var.iam_auth_db_user}"
        ]
      }
    ]
  })

  tags = merge(var.tags, { Name = "${var.identifier}-rds-iam-auth" })
}
