output "bastion_instance_id" { value = aws_instance.bastion.id }
output "bastion_public_ip" { value = aws_instance.bastion.public_ip }
output "bastion_private_ip" { value = aws_instance.bastion.private_ip }
output "ssh_command" {
  value = "ssh -i ~/.ssh/bankapp-key ec2-user@${aws_instance.bastion.public_ip}"
}
output "ssh_log_group" { value = aws_cloudwatch_log_group.bastion_ssh.name }
output "ssm_session_log_group" { value = aws_cloudwatch_log_group.ssm_sessions.name }
output "ssm_command" {
  value = "aws ssm start-session --target ${aws_instance.bastion.id} --profile kenbankapp"
}
