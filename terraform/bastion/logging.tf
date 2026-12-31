# Administrative activity logging (BANKAPPFEM-11)

# SSH logins and sudo on the bastion (from /var/log/secure via the CloudWatch agent)
resource "aws_cloudwatch_log_group" "bastion_ssh" {
  name              = "/${var.project}/bastion/secure"
  retention_in_days = 30
}

# Every SSM Session Manager session, keystroke output included
resource "aws_cloudwatch_log_group" "ssm_sessions" {
  name              = "/${var.project}/ssm-sessions"
  retention_in_days = 30
}

# Account-wide Session Manager preferences: stream all session output to CloudWatch
resource "aws_ssm_document" "session_preferences" {
  name            = "SSM-SessionManagerRunShell"
  document_type   = "Session"
  document_format = "JSON"
  content = jsonencode({
    schemaVersion = "1.0"
    description   = "Session Manager preferences: log all sessions to CloudWatch"
    sessionType   = "Standard_Stream"
    inputs = {
      cloudWatchLogGroupName      = aws_cloudwatch_log_group.ssm_sessions.name
      cloudWatchEncryptionEnabled = false
      cloudWatchStreamingEnabled  = true
      idleSessionTimeout          = "20"
      runAsEnabled                = false
    }
  })
}

# Lets the CloudWatch agent and Session Manager write logs
resource "aws_iam_role_policy_attachment" "cloudwatch_agent" {
  role       = aws_iam_role.bastion.name
  policy_arn = "arn:aws:iam::aws:policy/CloudWatchAgentServerPolicy"
}
