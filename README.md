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

## Referências

- [AWS — Terraform backend best practices](https://docs.aws.amazon.com/prescriptive-guidance/latest/terraform-aws-provider-best-practices/backend.html)
- [HashiCorp — S3 backend](https://developer.hashicorp.com/terraform/language/backend/s3)
- [HashiCorp — terraform init](https://developer.hashicorp.com/terraform/cli/commands/init)
