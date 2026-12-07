# Alocação do Elastic IP utilizado pelo NAT Gateway.
resource "aws_eip" "nat" {
  domain = "vpc"

  tags = {
    Name = "${local.name_prefix}-eip-nat-${var.nat_gateway_az}"
  }
}

# Criação do NAT Gateway na subnet pública selecionada.
resource "aws_nat_gateway" "main" {
  allocation_id     = aws_eip.nat.id
  subnet_id         = aws_subnet.public[var.nat_gateway_az].id
  connectivity_type = "public"

  tags = {
    Name = "${local.name_prefix}-nat-${var.nat_gateway_az}"
  }

  depends_on = [aws_internet_gateway.main]
}