###############################################################################
# Organizational Units (OUs)
###############################################################################

# OU para cuentas de seguridad (logs, monitoreo, auditoría)
resource "aws_organizations_organizational_unit" "security" {
  name      = "Security"
  parent_id = aws_organizations_organization.org.roots[0].id
}

# OU para cargas de trabajo (development, staging, production)
resource "aws_organizations_organizational_unit" "workloads" {
  name      = "Workloads"
  parent_id = aws_organizations_organization.org.roots[0].id
}

# OU para cuentas suspendidas/por cerrar (SCP bloquea todo)
resource "aws_organizations_organizational_unit" "suspended" {
  name      = "Suspended"
  parent_id = aws_organizations_organization.org.roots[0].id
}
