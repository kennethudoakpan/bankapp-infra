# BankApp infrastructure (Terraform)

All infrastructure for the BankApp project, built in **eu-west-3 (Paris)** in AWS account 876784288885.

## Prerequisites
- Terraform >= 1.10 and AWS CLI v2
- AWS CLI profile `kenbankapp` (IAM Identity Center, no access keys):
  `aws sso login --profile kenbankapp`
- State bucket created once with `scripts/bootstrap-state.sh`

## Layout and build order
Each folder is a separate stack with its own state file in
`s3://kenneth-bankapp-tfstate-876784288885-eu-west-3/<folder>/terraform.tfstate`.

| Order | Folder | What it builds | Depends on |
|---|---|---|---|
| 1 | `network/` | VPC, 6 subnets, internet gateway, NAT gateway, route tables | state bucket |
| 2 | `security/` | Security groups, EC2 key pair | `network` outputs |
| 3 | `bastion/` | Bastion host, SSH/SSM logging | `network`, `security` outputs |

Later stacks read earlier ones through `terraform_remote_state`, so they must be applied in this order.

## Build (per folder)
```bash
cd terraform/<folder>
terraform init
terraform fmt -check
terraform validate
terraform plan -out=tfplan
terraform apply tfplan
```
Always apply from a saved plan, so exactly what was reviewed is what gets built.

## Outputs (`network/`)
| Output | Used by |
|---|---|
| `vpc_id` | security groups, load balancers |
| `public_subnet_ids` | ALBs, bastion, NAT |
| `app_subnet_ids` | Jenkins, Nexus, SonarQube, Ansible, Docker hosts |
| `data_subnet_ids` | RDS subnet groups |
| `nat_public_ip` | allow-lists that need the outbound IP |

## Secrets
- No credentials in this repo. Terraform uses the SSO profile.
- Local values such as your IP go in `terraform.tfvars`, which is git-ignored.
- `*.tfstate`, `tfplan`, `*.pem` and `.env` are git-ignored.

## Bastion access

The bastion is the only server with a public IP. SSH is allowed from the admin IP only (`admin_cidr` in `security/terraform.tfvars`).

| Control | How |
|---|---|
| Key-only SSH | ed25519 key `bankapp-key`; private key stays on the admin laptop |
| Password and root login off | `/etc/ssh/sshd_config.d/01-hardening.conf` set by `user_data.sh` |
| Only port 22 open | `sg-bastion`; verified with `sudo ss -tlnp` |
| IMDSv2 only, encrypted disk | `metadata_options`, `root_block_device` |
| Logging | SSH logins to CloudWatch `/bankapp/bastion/secure`; Session Manager sessions to `/bankapp/ssm-sessions` |

Connect:
```bash
cd terraform/bastion
$(terraform output -raw ssh_command)      # SSH with the key
$(terraform output -raw ssm_command)      # or Session Manager, no open port needed
```

If SSH times out, your home IP has changed. Update it and re-apply `security`:
```bash
cd terraform/security
curl -s https://checkip.amazonaws.com | tr -d '[:space:]' | awk '{print "admin_cidr = \"" $1 "/32\""}' > terraform.tfvars
terraform plan -out=tfplan && terraform apply tfplan
```

Reach private servers only through the bastion:
```bash
ssh -J ec2-user@<bastion_public_ip> ec2-user@<private_ip> -i ~/.ssh/bankapp-key
```

Audit:
```bash
aws logs tail /bankapp/bastion/secure --since 1h --profile kenbankapp
aws logs tail /bankapp/ssm-sessions --since 1h --profile kenbankapp
```

## Destroy (controlled cleanup)
Destroy in **reverse build order**, so nothing is left depending on a deleted resource:
```bash
cd terraform/bastion && terraform destroy
cd ../security && terraform destroy
cd ../network && terraform destroy
```
Then check that nothing is still costing money in eu-west-3 (all should return empty):
```bash
terraform state list
aws ec2 describe-nat-gateways --filter Name=state,Values=available --profile kenbankapp --query "NatGateways[].NatGatewayId"
aws ec2 describe-addresses --profile kenbankapp --query "Addresses[].PublicIp"
aws rds describe-db-snapshots --snapshot-type manual --profile kenbankapp --query "DBSnapshots[].DBSnapshotIdentifier"
```

**Never destroy:** the state bucket and the Route 53 hosted zone `kenbankapp.click`. They're kept between builds and cost under $1 a month.
