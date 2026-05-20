###############################################################################
# Service Control Policies (SCPs)
###############################################################################
# SCPs son el arma más poderosa de Organizations.
# Restringen qué pueden hacer las cuentas hijas, sin importar qué permisos
# tenga el usuario dentro de esa cuenta.
#
# Ejemplo: si un SCP dice "no puedes crear EC2 en us-west-2",
# ni siquiera el admin de esa cuenta puede hacerlo.
###############################################################################

# ============================================================================
# SCP: Denegar regiones no autorizadas
# Solo permite usar us-east-1 (para no gastar en regiones que no usas)
# ============================================================================
resource "aws_organizations_policy" "deny_unused_regions" {
  name        = "deny-unused-regions"
  description = "Solo permite acciones en us-east-1. Bloquea todas las demás regiones."
  type        = "SERVICE_CONTROL_POLICY"

  content = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid       = "DenyAllOutsideAllowedRegions"
        Effect    = "Deny"
        NotAction = [
          # Servicios globales que no tienen región (siempre permitir)
          "iam:*",
          "organizations:*",
          "route53:*",
          "budgets:*",
          "support:*",
          "sts:*",
          "cloudfront:*",
        ]
        Resource = "*"
        Condition = {
          StringNotEquals = {
            "aws:RequestedRegion" = ["us-east-1"]
          }
        }
      }
    ]
  })
}

# ============================================================================
# SCP: Denegar instancias EC2 caras en development
# Bloquea cualquier instancia mayor a xlarge
# ============================================================================
resource "aws_organizations_policy" "deny_expensive_instances" {
  name        = "deny-expensive-instances"
  description = "Bloquea instancias EC2 mayores a xlarge en la OU Workloads"
  type        = "SERVICE_CONTROL_POLICY"

  content = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid    = "DenyLargeInstances"
        Effect = "Deny"
        Action = ["ec2:RunInstances"]
        Resource = ["arn:aws:ec2:*:*:instance/*"]
        Condition = {
          "ForAnyValue:StringLike" = {
            "ec2:InstanceType" = [
              "*.2xlarge",
              "*.4xlarge",
              "*.8xlarge",
              "*.9xlarge",
              "*.10xlarge",
              "*.12xlarge",
              "*.16xlarge",
              "*.18xlarge",
              "*.24xlarge",
              "*.metal",
              "p*.*",      # GPU instances (carísimas)
              "g*.*",      # GPU instances
              "inf*.*",    # Inferentia
              "trn*.*",    # Trainium
            ]
          }
        }
      }
    ]
  })
}

# ============================================================================
# SCP: Denegar desactivar CloudTrail y GuardDuty
# Nadie puede apagar la seguridad
# ============================================================================
resource "aws_organizations_policy" "protect_security_services" {
  name        = "protect-security-services"
  description = "Impide desactivar CloudTrail, GuardDuty y Config"
  type        = "SERVICE_CONTROL_POLICY"

  content = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid    = "ProtectCloudTrail"
        Effect = "Deny"
        Action = [
          "cloudtrail:DeleteTrail",
          "cloudtrail:StopLogging",
          "cloudtrail:UpdateTrail",
        ]
        Resource = "*"
      },
      {
        Sid    = "ProtectGuardDuty"
        Effect = "Deny"
        Action = [
          "guardduty:DeleteDetector",
          "guardduty:DisassociateFromMasterAccount",
          "guardduty:UpdateDetector",
        ]
        Resource = "*"
      },
      {
        Sid    = "ProtectConfig"
        Effect = "Deny"
        Action = [
          "config:DeleteConfigurationRecorder",
          "config:StopConfigurationRecorder",
        ]
        Resource = "*"
      }
    ]
  })
}

# ============================================================================
# SCP: Denegar salir de la Organization
# Ninguna cuenta puede irse sola
# ============================================================================
resource "aws_organizations_policy" "deny_leave_org" {
  name        = "deny-leave-organization"
  description = "Impide que una cuenta salga de la Organization"
  type        = "SERVICE_CONTROL_POLICY"

  content = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid      = "DenyLeaveOrg"
        Effect   = "Deny"
        Action   = ["organizations:LeaveOrganization"]
        Resource = "*"
      }
    ]
  })
}

###############################################################################
# Attachments - Aplicar SCPs a las OUs
###############################################################################

# Aplicar "deny regions" a toda la org (excepto management)
resource "aws_organizations_policy_attachment" "deny_regions_workloads" {
  policy_id = aws_organizations_policy.deny_unused_regions.id
  target_id = var.ou_workloads_id
}

# Aplicar "deny expensive instances" solo a Workloads
resource "aws_organizations_policy_attachment" "deny_expensive_workloads" {
  policy_id = aws_organizations_policy.deny_expensive_instances.id
  target_id = var.ou_workloads_id
}

# Aplicar "protect security" a toda la org
resource "aws_organizations_policy_attachment" "protect_security_all" {
  policy_id = aws_organizations_policy.protect_security_services.id
  target_id = var.ou_workloads_id
}

resource "aws_organizations_policy_attachment" "protect_security_sec" {
  policy_id = aws_organizations_policy.protect_security_services.id
  target_id = var.ou_security_id
}

# Aplicar "deny leave" a todas las OUs
resource "aws_organizations_policy_attachment" "deny_leave_workloads" {
  policy_id = aws_organizations_policy.deny_leave_org.id
  target_id = var.ou_workloads_id
}

resource "aws_organizations_policy_attachment" "deny_leave_security" {
  policy_id = aws_organizations_policy.deny_leave_org.id
  target_id = var.ou_security_id
}
