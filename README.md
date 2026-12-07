# Terraform AWS Network Foundation

![Terraform](https://img.shields.io/badge/Terraform-%3E%3D%201.10-7B42BC?logo=terraform&logoColor=white) ![AWS](https://img.shields.io/badge/AWS-Amazon%20S3-232F3E?logo=amazonwebservices&logoColor=FF9900)

Projeto de estudos de Infrastructure as Code (IaC) com Terraform e AWS, voltado à construção de uma infraestrutura de rede com ambientes independentes de desenvolvimento (DEV) e produção (PROD).

## Etapa 01 — Remote Backend

A `00-backend-stack` provisiona um bucket Amazon S3 por ambiente para armazenar os states das futuras stacks Terraform.

![Arquitetura de gerenciamento de state: bootstrap local e buckets S3 independentes para DEV e PROD](./00-backend-stack/docs/images/remote-backend-architecture.svg)

O bootstrap utiliza state local, pois os buckets ainda não existem na primeira inicialização. A futura `01-networking-stack` utilizará os buckets como backends remotos, com locking nativo do S3 (`use_lockfile = true`).

Cada bucket possui:

- Nome com sufixo hexadecimal aleatório de oito caracteres (`random_id`).
- Versionamento e criptografia SSE-S3 (AES256).
- Bloqueio de acesso público.
- Proteção contra destruição acidental: impede a destruição ou substituição do bucket pelo Terraform (`prevent_destroy = true`).

## Pré-requisitos

- Terraform >= 1.10
- Git e AWS CLI instalados.
- Conta AWS e perfil configurado com permissões para criar e administrar os buckets S3.

## Como reproduzir

### 1. Preparar o projeto

Clone o repositório:

```bash
git clone https://github.com/jsclibar/terraform-aws-network-foundation.git
```

Acesse a stack de backend:

```bash
cd terraform-aws-network-foundation/00-backend-stack
```

Configure `environments/dev.tfvars` com seu perfil e ID de conta AWS:

```hcl
environment    = "dev"
aws_profile    = "meu-perfil"
aws_account_id = "123456789012"
```

Faça o mesmo em `environments/prod.tfvars`, utilizando `environment = "prod"` e os dados da conta correspondente. A região padrão é `us-east-1`. Os valores acima são exemplos.

Confirme a identidade AWS antes de provisionar (substitua `meu-perfil` pelo perfil configurado):

```bash
aws sts get-caller-identity --profile meu-perfil
```

Crie o diretório que armazenará os states locais:

```bash
mkdir -p states
```

Padronize a formatação dos arquivos Terraform:

```bash
terraform fmt -recursive
```

### 2. Provisionar o ambiente DEV

Inicialize o backend local de DEV e instale os providers AWS e Random:

```bash
terraform init -backend-config=environments/dev.hcl
```

Verifique se a configuração é válida:

```bash
terraform validate
```

Visualize os recursos que serão criados:

```bash
terraform plan -var-file=environments/dev.tfvars
```

Em um ambiente novo, são esperados cinco recursos: o identificador aleatório, o bucket e suas três configurações.

Provisione os recursos. Revise o plano e confirme com `yes`:

```bash
terraform apply -var-file=environments/dev.tfvars
```

Consulte o nome do bucket criado:

```bash
terraform output -raw state_bucket_id
```

Confira os recursos gerenciados pelo state:

```bash
terraform state list
```

Execute um novo plano para verificar a idempotência da configuração (resultado esperado: `No changes`):

```bash
terraform plan -var-file=environments/dev.tfvars
```

### 3. Provisionar o ambiente PROD

Se DEV estiver ativo, selecione o backend de PROD sem migrar o state:

```bash
terraform init -reconfigure -backend-config=environments/prod.hcl
```

Revise o plano de produção:

```bash
terraform plan -var-file=environments/prod.tfvars
```

Provisione o bucket de produção e confirme com `yes`:

```bash
terraform apply -var-file=environments/prod.tfvars
```

Consulte o nome do bucket de produção:

```bash
terraform output -raw state_bucket_id
```

Para retornar a DEV, selecione novamente seu backend:

```bash
terraform init -reconfigure -backend-config=environments/dev.hcl
```

O `-reconfigure` é necessário ao alternar a configuração do backend no mesmo diretório, sem migrar o state. Não é necessário a cada `plan` ou `apply`. Sempre combine o `.hcl` e o `.tfvars` do mesmo ambiente.

## Resultado esperado

| Ambiente | State do bootstrap (local) | Bucket para futuras stacks (remoto) |
|---|---|---|
| DEV | `states/dev.tfstate` | `network-foundation-dev-tfstate-<random>` |
| PROD | `states/prod.tfstate` | `network-foundation-prod-tfstate-<random>` |

Guarde o nome real do bucket retornado pelo Terraform. Ele será utilizado no backend da stack de networking, que será implementada na próxima etapa.

## Segurança e custos

Não versione states, backups, planos, credenciais ou o diretório `.terraform/`. Mantenha backups seguros dos states locais e versione `.terraform.lock.hcl`. Os buckets são protegidos contra destruição pelo Terraform; sua remoção exige um procedimento deliberado. Recursos AWS podem gerar custos.

## Etapa 02 — AWS Networking

A `01-networking-stack` provisiona a fundação de rede na AWS para os ambientes DEV e PROD, utilizando os buckets S3 criados na etapa anterior como backends remotos, com locking nativo (`use_lockfile = true`).

### Arquitetura da VPC

![Arquitetura da VPC com subnets públicas e privadas, Internet Gateway, NAT Gateway e tabelas de roteamento](./01-networking-stack/docs/aws_vpc.svg)

Cada ambiente possui uma VPC exclusivamente IPv4, distribuída em duas Availability Zones na região `us-east-1`.

| Componente | Bloco CIDR | Availability Zone |
|---|---|---|
| VPC | `10.0.0.0/24` | Regional |
| Public Subnet A | `10.0.0.0/26` | `us-east-1a` |
| Public Subnet B | `10.0.0.64/26` | `us-east-1b` |
| Private Subnet A | `10.0.0.128/26` | `us-east-1a` |
| Private Subnet B | `10.0.0.192/26` | `us-east-1b` |

A arquitetura contempla:

- Um Internet Gateway (IGW) por VPC.
- Um NAT Gateway público na subnet pública A, associado a um Elastic IP.
- Uma tabela de roteamento pública compartilhada, com rota padrão (`0.0.0.0/0`) para o IGW.
- Uma tabela de roteamento privada compartilhada, com rota padrão (`0.0.0.0/0`) para o NAT Gateway.
- Criação de subnets e associações de roteamento utilizando `for_each`.
- Suporte a DNS, nomenclatura padronizada e tags centralizadas.

DEV e PROD utilizam o mesmo endereçamento, mas possuem VPCs e states independentes. A sobreposição dos CIDRs impede uma conexão direta entre as VPCs via VPC Peering.

### Como reproduzir a stack de networking

#### 1. Preparar a configuração

A partir da pasta `00-backend-stack`, acesse a stack de networking:

```bash
cd ../01-networking-stack
```

Configure `environments/dev.hcl` e `environments/prod.hcl` com os nomes reais dos respectivos buckets criados na Etapa 01, além do perfil, região e ID da conta AWS. A chave do state é `01-networking-stack/terraform.tfstate` em cada bucket.

Configure também `environments/dev.tfvars` e `environments/prod.tfvars` com os dados da conta e do ambiente correspondente. Verifique se o perfil AWS possui permissões para acessar o backend e provisionar os recursos de rede.

Padronize a formatação:

```bash
terraform fmt -recursive
```

#### 2. Provisionar o ambiente DEV

Inicialize o backend remoto de DEV:

```bash
terraform init -backend-config=environments/dev.hcl
```

Valide a configuração:

```bash
terraform validate
```

Visualize o plano de execução:

```bash
terraform plan -var-file=environments/dev.tfvars
```

Em um ambiente novo, são esperados 16 recursos gerenciados pelo Terraform.

Provisione a infraestrutura após revisar o plano e confirme com `yes`:

```bash
terraform apply -var-file=environments/dev.tfvars
```

Consulte as informações da infraestrutura:

```bash
terraform output
```

Confira os recursos gerenciados:

```bash
terraform state list
```

Verifique a idempotência da configuração (resultado esperado: `No changes`):

```bash
terraform plan -var-file=environments/dev.tfvars
```

#### 3. Provisionar o ambiente PROD

Selecione o backend remoto de PROD sem migrar o state de DEV:

```bash
terraform init -reconfigure -backend-config=environments/prod.hcl
```

Revise o plano de produção:

```bash
terraform plan -var-file=environments/prod.tfvars
```

Provisione a infraestrutura e confirme com `yes`:

```bash
terraform apply -var-file=environments/prod.tfvars
```

Consulte os outputs:

```bash
terraform output
```

Confira os recursos gerenciados:

```bash
terraform state list
```

Verifique a idempotência:

```bash
terraform plan -var-file=environments/prod.tfvars
```

Para retornar a DEV, selecione novamente seu backend:

```bash
terraform init -reconfigure -backend-config=environments/dev.hcl
```

Sempre combine o arquivo `.hcl` e o `.tfvars` do mesmo ambiente. O locking do S3 protege contra operações concorrentes sobre o mesmo state, mas não impede a seleção incorreta das variáveis.

### Resultado esperado da stack de networking

![Resultado esperado: ambientes DEV e PROD com backends S3 e VPCs independentes](./01-networking-stack/docs/result.svg)

| Recurso gerenciado pelo Terraform | DEV | PROD | Total |
|---|---:|---:|---:|
| VPC | 1 | 1 | 2 |
| Subnets públicas | 2 | 2 | 4 |
| Subnets privadas | 2 | 2 | 4 |
| Internet Gateway | 1 | 1 | 2 |
| NAT Gateway | 1 | 1 | 2 |
| Elastic IP | 1 | 1 | 2 |
| Route Tables | 2 | 2 | 4 |
| Rotas padrão | 2 | 2 | 4 |
| Associações de roteamento | 4 | 4 | 8 |
| **Total** | **16** | **16** | **32** |

### Segurança e custos da stack de networking

O NAT Gateway e o IPv4 público associado geram custos recorrentes, além de possíveis cobranças por tráfego. O uso de um único NAT Gateway por ambiente reduz os custos do laboratório, mas cria dependência da AZ-A para a saída à internet das subnets privadas. Esta arquitetura é educacional e não representa uma configuração de produção de alta disponibilidade.

Ao concluir os testes, selecione o backend do ambiente que deseja remover. Por exemplo, para DEV:

```bash
terraform init -reconfigure -backend-config=environments/dev.hcl
```

Revise o plano de destruição:

```bash
terraform plan -destroy -var-file=environments/dev.tfvars
```

Remova os recursos após revisar e confirmar:

```bash
terraform destroy -var-file=environments/dev.tfvars
```

Para PROD, utilize os arquivos `prod.hcl` e `prod.tfvars` nos comandos correspondentes. Os buckets S3 permanecem gerenciados pela `00-backend-stack`.

### Referências

- [AWS — Terraform backend best practices](https://docs.aws.amazon.com/prescriptive-guidance/latest/terraform-aws-provider-best-practices/backend.html)
- [HashiCorp — S3 backend](https://developer.hashicorp.com/terraform/language/backend/s3)
- [HashiCorp — terraform init](https://developer.hashicorp.com/terraform/cli/commands/init)
- [AWS — Amazon VPC](https://docs.aws.amazon.com/vpc/latest/userguide/what-is-amazon-vpc.html)
- [AWS — NAT Gateways](https://docs.aws.amazon.com/vpc/latest/userguide/vpc-nat-gateway.html)
- [HashiCorp — for_each](https://developer.hashicorp.com/terraform/language/meta-arguments/for_each)

