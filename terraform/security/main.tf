locals {
  vpc_id = data.terraform_remote_state.network.outputs.vpc_id

  groups = {
    app-alb   = "App ALB: public HTTPS for customers"
    tools-alb = "Tools ALB: Jenkins, Nexus, SonarQube for admins"
    bastion   = "Bastion host: SSH from admin IP only"
    jenkins   = "Jenkins server"
    sonarqube = "SonarQube server"
    nexus     = "Nexus repository"
    ansible   = "Ansible control node"
    docker    = "Docker hosts (stage and prod)"
    rds       = "RDS MySQL (stage and prod)"
  }

  # Rules from a CIDR (internet or admin IP)
  cidr_rules = {
    app-alb-https = { sg = "app-alb", port = 443, cidr = "0.0.0.0/0" }
    app-alb-http  = { sg = "app-alb", port = 80, cidr = "0.0.0.0/0" } # redirected to 443 by the ALB
    tools-alb     = { sg = "tools-alb", port = 443, cidr = var.admin_cidr }
    bastion-ssh   = { sg = "bastion", port = 22, cidr = var.admin_cidr }
  }

  # Rules from another security group (page 2 of the architecture diagram)
  sg_rules = {
    jenkins-from-toolsalb   = { sg = "jenkins", port = 8080, from = "tools-alb" }
    sonar-from-toolsalb     = { sg = "sonarqube", port = 9000, from = "tools-alb" }
    sonar-from-jenkins      = { sg = "sonarqube", port = 9000, from = "jenkins" }
    nexus-ui-from-toolsalb  = { sg = "nexus", port = 8081, from = "tools-alb" }
    nexus-ui-from-jenkins   = { sg = "nexus", port = 8081, from = "jenkins" }
    nexus-ui-from-docker    = { sg = "nexus", port = 8081, from = "docker" }
    nexus-reg-from-toolsalb = { sg = "nexus", port = 8085, from = "tools-alb" }
    nexus-reg-from-jenkins  = { sg = "nexus", port = 8085, from = "jenkins" }
    nexus-reg-from-docker   = { sg = "nexus", port = 8085, from = "docker" }
    ansible-from-bastion    = { sg = "ansible", port = 22, from = "bastion" }
    docker-from-appalb      = { sg = "docker", port = 8080, from = "app-alb" }
    docker-ssh-from-ansible = { sg = "docker", port = 22, from = "ansible" }
    docker-ssh-from-bastion = { sg = "docker", port = 22, from = "bastion" }
    rds-from-docker         = { sg = "rds", port = 3306, from = "docker" }
  }
}

resource "aws_security_group" "this" {
  for_each    = local.groups
  name        = "${var.project}-sg-${each.key}"
  description = each.value
  vpc_id      = local.vpc_id
  tags        = { Name = "${var.project}-sg-${each.key}" }
}

resource "aws_vpc_security_group_ingress_rule" "cidr" {
  for_each          = local.cidr_rules
  security_group_id = aws_security_group.this[each.value.sg].id
  ip_protocol       = "tcp"
  from_port         = each.value.port
  to_port           = each.value.port
  cidr_ipv4         = each.value.cidr
  description       = each.key
}

resource "aws_vpc_security_group_ingress_rule" "sg" {
  for_each                     = local.sg_rules
  security_group_id            = aws_security_group.this[each.value.sg].id
  ip_protocol                  = "tcp"
  from_port                    = each.value.port
  to_port                      = each.value.port
  referenced_security_group_id = aws_security_group.this[each.value.from].id
  description                  = each.key
}

# Outbound: allowed everywhere (private hosts still only reach the internet via the NAT)
resource "aws_vpc_security_group_egress_rule" "all" {
  for_each          = local.groups
  security_group_id = aws_security_group.this[each.key].id
  ip_protocol       = "-1"
  cidr_ipv4         = "0.0.0.0/0"
  description       = "all outbound"
}
