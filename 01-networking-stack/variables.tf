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

variable "vpc_cidr" {
  description = "Bloco CIDR IPv4 da VPC."
  type        = string

  validation {
    condition     = can(cidrnetmask(var.vpc_cidr))
    error_message = "O bloco CIDR da VPC deve ser um CIDR IPv4 válido."
  }
}

variable "public_subnets" {
  description = "Configuração das subnets públicas da VPC."

  type = map(object({
    cidr_block        = string
    availability_zone = string
  }))
}

variable "private_subnets" {
  description = "Configuração das subnets privadas da VPC."

  type = map(object({
    cidr_block        = string
    availability_zone = string
  }))
}

variable "nat_gateway_az" {
  description = "Chave da subnet pública onde o NAT Gateway será criado."
  type        = string

  validation {
    condition     = contains(keys(var.public_subnets), var.nat_gateway_az)
    error_message = "A chave deve corresponder a uma subnet pública existente."
  }
}