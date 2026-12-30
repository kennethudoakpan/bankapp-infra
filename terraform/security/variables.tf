variable "region" {
  type    = string
  default = "eu-west-3"
}
variable "aws_profile" {
  type    = string
  default = "kenbankapp"
}
variable "project" {
  type    = string
  default = "bankapp"
}
variable "admin_cidr" {
  description = "Your public IP as /32. Set in terraform.tfvars (git-ignored), never committed."
  type        = string
  validation {
    condition     = can(cidrhost(var.admin_cidr, 0)) && endswith(var.admin_cidr, "/32")
    error_message = "admin_cidr must be a single IP in CIDR form, e.g. 1.2.3.4/32."
  }
}
