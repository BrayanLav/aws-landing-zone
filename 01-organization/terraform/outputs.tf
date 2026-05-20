output "organization_id" {
  description = "ID de la Organization"
  value       = aws_organizations_organization.org.id
}

output "organization_root_id" {
  description = "ID del root de la Organization"
  value       = aws_organizations_organization.org.roots[0].id
}

output "security_account_id" {
  description = "Account ID de la cuenta security"
  value       = aws_organizations_account.security.id
}

output "development_account_id" {
  description = "Account ID de la cuenta development"
  value       = aws_organizations_account.development.id
}

output "ou_security_id" {
  description = "ID de la OU Security"
  value       = aws_organizations_organizational_unit.security.id
}

output "ou_workloads_id" {
  description = "ID de la OU Workloads"
  value       = aws_organizations_organizational_unit.workloads.id
}

output "assume_role_security" {
  description = "Comando para acceder a la cuenta security"
  value       = "aws sts assume-role --role-arn arn:aws:iam::${aws_organizations_account.security.id}:role/OrganizationAccountAccessRole --role-session-name admin"
}

output "assume_role_development" {
  description = "Comando para acceder a la cuenta development"
  value       = "aws sts assume-role --role-arn arn:aws:iam::${aws_organizations_account.development.id}:role/OrganizationAccountAccessRole --role-session-name admin"
}
