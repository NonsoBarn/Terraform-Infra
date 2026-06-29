# Infrastructure — Terraform

AWS infrastructure for Node.js backend stack.

## Stack

- **EC2** — Node.js application server (public subnet)
- **RDS** — PostgreSQL database (private subnet)
- **ElastiCache** — Redis cache (private subnet)

## Architecture

```
Internet → IGW → VPC → Public Subnet (EC2)
                     → Private Subnet A (RDS primary + ElastiCache)
                     → Private Subnet B (RDS standby)
```

## Prerequisites

- Terraform >= 1.0
- AWS CLI configured (`aws configure`)
- SSH key at `~/.ssh/id_rsa.pub`

## Setup

1. Copy the example vars file:
   ```bash
   cp terraform.tfvars.example terraform.tfvars
   ```

2. Fill in your real values in `terraform.tfvars`:
   ```bash
   # Find your IP
   curl ifconfig.me
   ```

3. Initialise Terraform:
   ```bash
   terraform init
   ```

4. Review the plan:
   ```bash
   terraform plan
   ```

5. Deploy:
   ```bash
   terraform apply
   ```

## After Deploy

Terraform prints these outputs — use them to configure your app:

```
ec2_public_ip  = "xx.xx.xx.xx"
rds_endpoint   = "xxx.rds.amazonaws.com:5432"
redis_endpoint = "xxx.cache.amazonaws.com"
```

SSH into EC2:
```bash
ssh -i ~/.ssh/id_rsa ubuntu@<ec2_public_ip>
```

## Teardown

```bash
terraform destroy
```

## Files

```
main.tf                  → all resources
variables.tf             → variable declarations
outputs.tf               → values exposed after deploy
terraform.tfvars         → your real values (gitignored)
terraform.tfvars.example → template to copy from
.gitignore               → keeps secrets out of git
```

## Security Notes

- RDS and ElastiCache are in private subnets — not reachable from internet
- SSH access locked to your IP only
- Database password marked sensitive — never printed in logs
- terraform.tfvars is gitignored — never commit it
