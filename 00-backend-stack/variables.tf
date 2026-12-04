variable "project_name" {
  description = "Nome do projeto de infraestrutura."
  type        = string
  default     = "network-foundation"
}

variable "environment" {
  description = "Ambiente de provisionamento da infraestrutura."
  type        = string

  validation {
    condition     = contains(["dev", "prod"], var.environment)
    error_message = "O ambiente deve ser dev ou prod."
  }
}

variable "aws_region" {
  description = "Região da AWS onde os recursos serão criados."
  type        = string
  default     = "us-east-1"
}

variable "aws_profile" {
  description = "Perfil da AWS configurado localmente na máquina."
  type        = string
}

variable "aws_account_id" {
  description = "ID da conta AWS onde os recursos serão criados."
  type        = string

  validation {
    condition     = can(regex("^[0-9]{12}$", var.aws_account_id))
    error_message = "O ID da conta AWS deve conter 12 dígitos numéricos."
  }
}