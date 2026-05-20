variable "monthly_budget_total" {
  description = "Presupuesto mensual total para toda la organización (USD)"
  type        = string
  default     = "50"
}

variable "monthly_budget_development" {
  description = "Presupuesto mensual para la cuenta development (USD)"
  type        = string
  default     = "30"
}

variable "alert_email" {
  description = "Email donde llegan las alertas de costos"
  type        = string
}

variable "development_account_id" {
  description = "Account ID de la cuenta development (output de etapa 1)"
  type        = string
}

variable "ou_workloads_id" {
  description = "ID de la OU Workloads (output de etapa 1)"
  type        = string
}
