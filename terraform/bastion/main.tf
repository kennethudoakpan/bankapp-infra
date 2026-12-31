# Latest Amazon Linux 2023 AMI, looked up at plan time (no hardcoded AMI ID)
data "aws_ssm_parameter" "al2023" {
  name = "/aws/service/ami-amazon-linux-latest/al2023-ami-kernel-default-x86_64"
}

# IAM role so the bastion can also be reached through SSM Session Manager (no open port needed)
resource "aws_iam_role" "bastion" {
  name = "${var.project}-bastion-role"
  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow"
      Principal = { Service = "ec2.amazonaws.com" }
      Action    = "sts:AssumeRole"
    }]
  })
}

resource "aws_iam_role_policy_attachment" "ssm" {
  role       = aws_iam_role.bastion.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore"
}

resource "aws_iam_instance_profile" "bastion" {
  name = "${var.project}-bastion-profile"
  role = aws_iam_role.bastion.name
}

resource "aws_instance" "bastion" {
  ami                         = data.aws_ssm_parameter.al2023.value
  instance_type               = var.instance_type
  subnet_id                   = data.terraform_remote_state.network.outputs.public_subnet_ids[0]
  vpc_security_group_ids      = [data.terraform_remote_state.security.outputs.security_group_ids["bastion"]]
  key_name                    = data.terraform_remote_state.security.outputs.key_pair_name
  iam_instance_profile        = aws_iam_instance_profile.bastion.name
  associate_public_ip_address = true

  user_data = templatefile("${path.module}/user_data.sh", {
    ssh_log_group = aws_cloudwatch_log_group.bastion_ssh.name
  })
  user_data_replace_on_change = true

  # IMDSv2 only: blocks a common credential-theft technique
  metadata_options {
    http_tokens   = "required"
    http_endpoint = "enabled"
  }

  root_block_device {
    volume_type = "gp3"
    volume_size = 8
    encrypted   = true
  }

  tags = { Name = "${var.project}-bastion" }

  lifecycle {
    ignore_changes = [ami] # don't rebuild the bastion every time a new AMI is released
  }
}
