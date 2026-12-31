output "security_group_ids" {
  description = "Security group ID per role, e.g. security_group_ids[\"docker\"]"
  value       = { for k, sg in aws_security_group.this : k => sg.id }
}

output "key_pair_name" {
  description = "Name of the EC2 key pair to use for instances"
  value       = aws_key_pair.bankapp.key_name
}
