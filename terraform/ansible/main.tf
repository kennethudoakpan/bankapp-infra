# Ansible control node: private app subnet, no public IP, reached only through the bastion.
module "ansible" {
  source = "../modules/ec2-hardened"

  project            = var.project
  name               = "ansible"
  instance_type      = var.instance_type
  subnet_id          = data.terraform_remote_state.network.outputs.app_subnet_ids[0]
  security_group_ids = [data.terraform_remote_state.security.outputs.security_group_ids["ansible"]]
  key_name           = data.terraform_remote_state.security.outputs.key_pair_name

  # Read-only EC2 access for Ansible's dynamic inventory (finds servers by tag)
  extra_policy_arns = ["arn:aws:iam::aws:policy/AmazonEC2ReadOnlyAccess"]

  extra_user_data = <<-SCRIPT
    # Python 3.11: the AL2023 default (3.9) only supports an end-of-life ansible-core
    dnf -y install python3.11 python3.11-pip git
    python3.11 -m pip install --no-cache-dir ansible boto3 botocore
    sudo -u ec2-user /usr/local/bin/ansible-galaxy collection install amazon.aws community.docker

    # Ansible's own SSH key: private half stays on this server, public half goes to SSM
    sudo -u ec2-user ssh-keygen -t ed25519 -N "" -f /home/ec2-user/.ssh/id_ed25519 -C "ansible@bankapp"
    for i in $(seq 1 30); do
      aws ssm put-parameter --region eu-west-3 --name "/bankapp/ansible/public-key" --type String --overwrite \
        --value "$(cat /home/ec2-user/.ssh/id_ed25519.pub)" && break
      sleep 10
    done
  SCRIPT

  tags = { Role = "ansible" }
}

# Lets the Ansible server publish ONLY its own public key
resource "aws_iam_role_policy" "publish_public_key" {
  name = "publish-ansible-public-key"
  role = module.ansible.role_name
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect   = "Allow"
      Action   = ["ssm:PutParameter"]
      Resource = "arn:aws:ssm:eu-west-3:876784288885:parameter/bankapp/ansible/public-key"
    }]
  })
}
