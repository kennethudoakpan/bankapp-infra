# Stage Docker host: private app subnet, configured by Ansible (BANKAPPFEM-16).
# Prod hosts come later in an Auto Scaling group (BANKAPPFEM-29).
module "docker_stage" {
  source = "../modules/ec2-hardened"

  project            = var.project
  name               = "docker-stage"
  instance_type      = var.instance_type
  subnet_id          = data.terraform_remote_state.network.outputs.app_subnet_ids[0]
  security_group_ids = [data.terraform_remote_state.security.outputs.security_group_ids["docker"]]
  key_name           = data.terraform_remote_state.security.outputs.key_pair_name

  # Role/Env tags are how Ansible's dynamic inventory finds this host
  tags = { Role = "docker", Env = "stage" }

  # Trust the Ansible server's public key (published to SSM by the Ansible server at boot)
  extra_user_data = <<-SCRIPT
    for i in $(seq 1 30); do
      KEY=$(aws ssm get-parameter --region eu-west-3 --name "/bankapp/ansible/public-key" \
        --query Parameter.Value --output text) && break
      sleep 10
    done
    echo "$KEY" >> /home/ec2-user/.ssh/authorized_keys
  SCRIPT
}
