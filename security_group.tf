##############################################################
# Security Group for RDS
##############################################################
resource "aws_security_group" "this" {
  count = var.create_security_group ? 1 : 0

  name        = var.security_group_name != null ? var.security_group_name : "${var.identifier}-rds-sg"
  description = "Security group for RDS ${var.identifier}"
  vpc_id      = var.vpc_id

  tags = merge(var.tags, { Name = "${var.identifier}-rds-sg" })

  lifecycle {
    create_before_destroy = true
  }
}

resource "aws_vpc_security_group_ingress_rule" "this" {
  for_each = var.create_security_group ? { for idx, r in var.security_group_ingress_rules : idx => r } : {}

  security_group_id = aws_security_group.this[0].id

  from_port                    = each.value.from_port
  to_port                      = each.value.to_port
  ip_protocol                  = each.value.protocol
  cidr_ipv4                    = try(each.value.cidr_ipv4, null)
  cidr_ipv6                    = try(each.value.cidr_ipv6, null)
  referenced_security_group_id = try(each.value.referenced_security_group_id, null)
  description                  = try(each.value.description, null)

  tags = merge(var.tags, { Name = try(each.value.description, "rds-ingress-${each.key}") })
}

resource "aws_vpc_security_group_egress_rule" "this" {
  for_each = var.create_security_group ? { for idx, r in var.security_group_egress_rules : idx => r } : {}

  security_group_id = aws_security_group.this[0].id

  from_port                    = each.value.from_port
  to_port                      = each.value.to_port
  ip_protocol                  = each.value.protocol
  cidr_ipv4                    = try(each.value.cidr_ipv4, null)
  cidr_ipv6                    = try(each.value.cidr_ipv6, null)
  referenced_security_group_id = try(each.value.referenced_security_group_id, null)
  description                  = try(each.value.description, null)

  tags = merge(var.tags, { Name = try(each.value.description, "rds-egress-${each.key}") })
}
