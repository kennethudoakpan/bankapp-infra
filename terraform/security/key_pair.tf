# SSH key pair for the bastion and private servers.
# The key is generated on the admin's laptop with ssh-keygen; only the PUBLIC key is uploaded.
# The private key never leaves the laptop and never enters Terraform state.
variable "public_key_path" {
  description = "Path to the SSH public key created with ssh-keygen"
  type        = string
  default     = "~/.ssh/bankapp-key.pub"
}

resource "aws_key_pair" "bankapp" {
  key_name   = "${var.project}-key"
  public_key = file(pathexpand(var.public_key_path))
  tags       = { Name = "${var.project}-key" }
}
