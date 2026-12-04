# Gera um identificador aleatório para garantir
# maior unicidade ao nome do bucket S3.
resource "random_id" "state" {
  byte_length = 4
}