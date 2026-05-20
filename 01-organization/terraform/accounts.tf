###############################################################################
# Cuentas hijas
###############################################################################

# Cuenta de seguridad: CloudTrail, GuardDuty, Security Hub, Config
resource "aws_organizations_account" "security" {
  name      = "security"
  email     = var.security_account_email
  parent_id = aws_organizations_organizational_unit.security.id

  # Rol que la management account puede asumir para administrar esta cuenta
  role_name = "OrganizationAccountAccessRole"

  close_on_deletion = true

  tags = {
    Environment = "security"
    Purpose     = "centralized-security-services"
  }

  lifecycle {
    prevent_destroy = true
  }
}

# Cuenta de desarrollo: donde haces labs, pruebas, etc.
resource "aws_organizations_account" "development" {
  name      = "development"
  email     = var.development_account_email
  parent_id = aws_organizations_organizational_unit.workloads.id

  role_name = "OrganizationAccountAccessRole"

  close_on_deletion = true

  tags = {
    Environment = "development"
    Purpose     = "labs-and-experimentation"
  }

  lifecycle {
    prevent_destroy = true
  }
}
