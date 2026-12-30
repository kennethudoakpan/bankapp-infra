# BankApp infrastructure (Terraform)

All infrastructure for the BankApp project, built in **eu-west-3 (Paris)** in AWS account 876784288885.

## Prerequisites
- Terraform >= 1.10 and AWS CLI v2
- AWS CLI profile `kenbankapp` (IAM Identity Center, no access keys)
- State bucket created once with `scripts/bootstrap-state.sh`

## Layout and build order
Each folder is a separate stack with its own state file in
`s3://kenneth-bankapp-tfstate-876784288885-eu-west-3/<folder>/terraform.tfstate`.

| Order | Folder | What it builds | Depends on |
|---|---|---|---|
| 1 | `network/` | VPC, 6 subnets, internet gateway, NAT gateway, route tables | state bucket |
| 2 | `security/` | Security groups | `network` outputs |

Later stacks read earlier ones through `terraform_remote_state`, so they must be applied in this order.

## Build (per folder)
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

## Destroy (controlled cleanup)
Destroy in **reverse build order**, so nothing is left depending on a deleted resource:
Then check that nothing is still costing money in eu-west-3:
All should return empty lists.

**Never destroy:** the state bucket and the Route 53 hosted zone `kenbankapp.click`. They're kept between builds and cost under $1 a month.
