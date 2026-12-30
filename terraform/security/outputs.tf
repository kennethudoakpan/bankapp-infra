output "security_group_ids" {
  description = "Security group ID per role, e.g. security_group_ids[\"docker\"]"
  value       = { for k, sg in aws_security_group.this : k => sg.id }
}
