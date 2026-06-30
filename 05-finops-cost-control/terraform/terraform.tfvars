# ============================================================================
# ⚠️  CAMBIAR ESTOS VALORES antes de ejecutar terraform apply
# ============================================================================
# Para obtener development_account_id y ou_workloads_id:
#   cd ../01-organization/terraform/
#   terraform output development_account_id
#   terraform output ou_workloads_id

alert_email                = "tucorreo@gmail.com"   # ← CAMBIAR por tu email
monthly_budget_total       = "50"                   # USD/mes para toda la org
monthly_budget_development = "30"                   # USD/mes solo para la cuenta dev
development_account_id     = "123456789012"         # ← CAMBIAR (output etapa 1)
ou_workloads_id            = "ou-xxxx-xxxxxxxx"     # ← CAMBIAR (output etapa 1)
