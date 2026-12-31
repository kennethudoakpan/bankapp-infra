output "ansible_instance_id" { value = module.ansible.instance_id }
output "ansible_private_ip" { value = module.ansible.private_ip }
output "ssh_command" {
  description = "SSH to Ansible by jumping through the bastion"
  value       = "ssh -i ~/.ssh/bankapp-key -J ec2-user@${data.terraform_remote_state.bastion.outputs.bastion_public_ip} ec2-user@${module.ansible.private_ip}"
}
