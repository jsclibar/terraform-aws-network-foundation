output "vpc_id" {
  description = "ID da VPC criada."
  value       = aws_vpc.main.id
}

output "vpc_cidr" {
  description = "Bloco CIDR da VPC criada."
  value       = aws_vpc.main.cidr_block
}

output "internet_gateway_id" {
  description = "ID do Internet Gateway."
  value       = aws_internet_gateway.main.id
}

output "nat_gateway_id" {
  description = "ID do NAT Gateway."
  value       = aws_nat_gateway.main.id
}

output "nat_gateway_public_ip" {
  description = "Endereço IPv4 público associado ao NAT Gateway."
  value       = aws_eip.nat.public_ip
}

output "public_subnet_ids" {
  description = "Mapa de IDs das subnets públicas."

  value = {
    for key, subnet in aws_subnet.public : key => subnet.id
  }
}

output "private_subnet_ids" {
  description = "Mapa de IDs das subnets privadas."

  value = {
    for key, subnet in aws_subnet.private : key => subnet.id
  }
}

output "public_route_table_id" {
  description = "ID da tabela de roteamento pública."
  value       = aws_route_table.public.id
}

output "private_route_table_id" {
  description = "ID da tabela de roteamento privada."
  value       = aws_route_table.private.id
}