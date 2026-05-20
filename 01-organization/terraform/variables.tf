variable "aws_region" {
  description = "Región principal para la management account"
  type        = string
  default     = "us-east-1"
}

variable "security_account_email" {
  description = "Email para la cuenta de seguridad (debe ser único, no usado en otra cuenta AWS)"
  type        = string

  validation {
    condition     = can(regex("^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\\.[a-zA-Z]{2,}$", var.security_account_email))
    error_message = "Debe ser un email válido."
  }
}

variable "development_account_email" {
  description = "Email para la cuenta de desarrollo (debe ser único, no usado en otra cuenta AWS)"
  type        = string

  validation {
    condition     = can(regex("^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\\.[a-zA-Z]{2,}$", var.development_account_email))
    error_message = "Debe ser un email válido."
  }
}
