###############################################################################
# Provider - Management Account
###############################################################################

provider "aws" {
  region = var.aws_region

  default_tags {
    tags = {
      Project   = "aws-landing-zone"
      ManagedBy = "terraform"
      Owner     = "platform-team"
    }
  }
}

###############################################################################
# Organization
###############################################################################

resource "aws_organizations_organization" "org" {
  feature_set = "ALL"

  # Servicios que pueden operar a nivel de toda la organización
  aws_service_access_principals = [
    "cloudtrail.amazonaws.com",
    "config.amazonaws.com",
    "guardduty.amazonaws.com",
    "securityhub.amazonaws.com",
    "sso.amazonaws.com",
    "tagpolicies.tag.amazonaws.com",
    "reporting.trustedadvisor.amazonaws.com",
    "cost-explorer.amazonaws.com",
    "member.org.stacksets.cloudformation.amazonaws.com",
  ]

  # Tipos de políticas habilitadas
  enabled_policy_types = [
    "SERVICE_CONTROL_POLICY",
    "TAG_POLICY",
  ]
}
