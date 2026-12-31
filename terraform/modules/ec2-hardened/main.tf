# Reusable hardened EC2 server: AL2023, IMDSv2, encrypted disk, SSM + CloudWatch logging.
data "aws_ssm_parameter" "al2023" {
  name = "/aws/service/ami-amazon-linux-latest/al2023-ami-kernel-default-x86_64"
}

resource "aws_cloudwatch_log_group" "secure" {
  name              = "/${var.project}/${var.name}/secure"
  retention_in_days = 30
}

resource "aws_iam_role" "this" {
  name = "${var.project}-${var.name}-role"
  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow"
      Principal = { Service = "ec2.amazonaws.com" }
      Action    = "sts:AssumeRole"
    }]
  })
}

resource "aws_iam_role_policy_attachment" "this" {
  for_each = toset(concat([
    "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore",
    "arn:aws:iam::aws:policy/CloudWatchAgentServerPolicy",
  ], var.extra_policy_arns))
  role       = aws_iam_role.this.name
  policy_arn = each.value
}

resource "aws_iam_instance_profile" "this" {
  name = "${var.project}-${var.name}-profile"
  role = aws_iam_role.this.name
}

resource "aws_instance" "this" {
  ami                         = data.aws_ssm_parameter.al2023.value
  instance_type               = var.instance_type
  subnet_id                   = var.subnet_id
  vpc_security_group_ids      = var.security_group_ids
  key_name                    = var.key_name
  iam_instance_profile        = aws_iam_instance_profile.this.name
  associate_public_ip_address = var.associate_public_ip

  user_data = templatefile("${path.module}/user_data.sh.tftpl", {
    project              = var.project
    name                 = var.name
    log_group            = aws_cloudwatch_log_group.secure.name
    allow_tcp_forwarding = var.allow_tcp_forwarding ? "yes" : "no"
    extra_user_data      = var.extra_user_data
  })
  user_data_replace_on_change = true

  metadata_options {
    http_tokens   = "required"
    http_endpoint = "enabled"
  }

  root_block_device {
    volume_type = "gp3"
    volume_size = var.volume_size
    encrypted   = true
  }

  tags = merge(var.tags, { Name = "${var.project}-${var.name}" })

  lifecycle {
    ignore_changes = [ami]
  }
}
