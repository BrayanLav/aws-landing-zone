###############################################################################
# FinOps & Cost Control
###############################################################################
# Configurar alertas de costos, budgets por cuenta, y tags obligatorios.
# Todo esto se configura desde la management account.
###############################################################################

terraform {
  required_version = ">= 1.10.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.80"
    }
  }
}

provider "aws" {
  region = "us-east-1"

  default_tags {
    tags = {
      Project   = "aws-landing-zone"
      ManagedBy = "terraform"
    }
  }
}

###############################################################################
# Budget Global (toda la organización)
###############################################################################
resource "aws_budgets_budget" "monthly_total" {
  name         = "monthly-total-organization"
  budget_type  = "COST"
  limit_amount = var.monthly_budget_total
  limit_unit   = "USD"
  time_unit    = "MONTHLY"

  notification {
    comparison_operator       = "GREATER_THAN"
    threshold                 = 50
    threshold_type            = "PERCENTAGE"
    notification_type         = "ACTUAL"
    subscriber_email_addresses = [var.alert_email]
  }

  notification {
    comparison_operator       = "GREATER_THAN"
    threshold                 = 80
    threshold_type            = "PERCENTAGE"
    notification_type         = "ACTUAL"
    subscriber_email_addresses = [var.alert_email]
  }

  notification {
    comparison_operator       = "GREATER_THAN"
    threshold                 = 100
    threshold_type            = "PERCENTAGE"
    notification_type         = "ACTUAL"
    subscriber_email_addresses = [var.alert_email]
  }
}

###############################################################################
# Budget para la cuenta Development (la que más gasta en labs)
###############################################################################
resource "aws_budgets_budget" "development_account" {
  name         = "development-account-budget"
  budget_type  = "COST"
  limit_amount = var.monthly_budget_development
  limit_unit   = "USD"
  time_unit    = "MONTHLY"

  cost_filter {
    name   = "LinkedAccount"
    values = [var.development_account_id]
  }

  notification {
    comparison_operator       = "GREATER_THAN"
    threshold                 = 80
    threshold_type            = "PERCENTAGE"
    notification_type         = "ACTUAL"
    subscriber_email_addresses = [var.alert_email]
  }

  notification {
    comparison_operator       = "GREATER_THAN"
    threshold                 = 100
    threshold_type            = "PERCENTAGE"
    notification_type         = "FORECASTED"
    subscriber_email_addresses = [var.alert_email]
  }
}

###############################################################################
# Tag Policy (forzar tags en recursos)
###############################################################################
resource "aws_organizations_policy" "require_tags" {
  name        = "require-cost-allocation-tags"
  description = "Fuerza que ciertos tags existan en recursos para cost allocation"
  type        = "TAG_POLICY"

  content = jsonencode({
    tags = {
      Project = {
        tag_key = {
          "@@assign" = "Project"
        }
        enforced_for = {
          "@@assign" = [
            "ec2:instance",
            "ec2:volume",
            "rds:db",
            "s3:bucket",
            "lambda:function",
            "eks:cluster",
          ]
        }
      }
      Owner = {
        tag_key = {
          "@@assign" = "Owner"
        }
        enforced_for = {
          "@@assign" = [
            "ec2:instance",
            "ec2:volume",
            "rds:db",
            "eks:cluster",
          ]
        }
      }
      Environment = {
        tag_key = {
          "@@assign" = "Environment"
        }
        tag_value = {
          "@@assign" = ["development", "staging", "production", "security"]
        }
        enforced_for = {
          "@@assign" = [
            "ec2:instance",
            "rds:db",
            "eks:cluster",
          ]
        }
      }
    }
  })
}

# Aplicar tag policy a toda la organización
resource "aws_organizations_policy_attachment" "tags_workloads" {
  policy_id = aws_organizations_policy.require_tags.id
  target_id = var.ou_workloads_id
}
