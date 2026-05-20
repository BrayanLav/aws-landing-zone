variable "aws_region" {
  type    = string
  default = "us-east-1"
}

variable "ou_workloads_id" {
  description = "ID de la OU Workloads (output de etapa 1)"
  type        = string
}

variable "ou_security_id" {
  description = "ID de la OU Security (output de etapa 1)"
  type        = string
}
