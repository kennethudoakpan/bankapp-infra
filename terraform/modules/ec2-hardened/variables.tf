variable "project" { type = string }
variable "name" {
  description = "Server role, e.g. ansible, jenkins"
  type        = string
}
variable "subnet_id" { type = string }
variable "security_group_ids" { type = list(string) }
variable "key_name" { type = string }
variable "instance_type" {
  type    = string
  default = "t3.small"
}
variable "volume_size" {
  type    = number
  default = 20
}
variable "associate_public_ip" {
  type    = bool
  default = false
}
variable "allow_tcp_forwarding" {
  description = "Only the bastion needs this (for ProxyJump)"
  type        = bool
  default     = false
}
variable "extra_policy_arns" {
  description = "Extra managed policies for this server's role"
  type        = list(string)
  default     = []
}
variable "extra_user_data" {
  description = "Role-specific install script, appended after the hardening"
  type        = string
  default     = ""
}
variable "tags" {
  description = "Extra tags, e.g. Role and Env, used by Ansible's dynamic inventory"
  type        = map(string)
  default     = {}
}
