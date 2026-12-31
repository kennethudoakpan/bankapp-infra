#!/bin/bash
# Bastion hardening and log shipping. Runs once at first boot.
set -euxo pipefail

# 1. SSH hardening: key-only, no root, few retries. 01- loads before the distro defaults, so it wins.
cat > /etc/ssh/sshd_config.d/01-hardening.conf <<'EOF'
PasswordAuthentication no
KbdInteractiveAuthentication no
PermitRootLogin no
MaxAuthTries 3
LoginGraceTime 30
X11Forwarding no
AllowAgentForwarding no
# Needed so admins can ProxyJump through the bastion to private servers
AllowTcpForwarding yes
EOF
sshd -t
systemctl reload sshd

# 2. Security patches
dnf -y upgrade --security

# 3. Write SSH auth events to /var/log/secure (AL2023 logs to journald only by default)
dnf -y install rsyslog amazon-cloudwatch-agent
systemctl enable --now rsyslog

# 4. Ship /var/log/secure to CloudWatch Logs
cat > /opt/aws/amazon-cloudwatch-agent/etc/amazon-cloudwatch-agent.json <<EOF
{
  "logs": {
    "logs_collected": {
      "files": {
        "collect_list": [
          {
            "file_path": "/var/log/secure",
            "log_group_name": "${ssh_log_group}",
            "log_stream_name": "{instance_id}"
          }
        ]
      }
    }
  }
}
EOF
/opt/aws/amazon-cloudwatch-agent/bin/amazon-cloudwatch-agent-ctl -a fetch-config -m ec2 -s \
  -c file:/opt/aws/amazon-cloudwatch-agent/etc/amazon-cloudwatch-agent.json
