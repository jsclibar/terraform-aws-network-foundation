locals {
  name_prefix = "${var.project_name}-${var.environment}"

  state_bucket_name = "${local.name_prefix}-tfstate-${random_id.state.hex}"

  common_tags = {
    Project     = var.project_name
    Environment = var.environment
    ManagedBy   = "Terraform"
    Stack       = "backend"
  }
}