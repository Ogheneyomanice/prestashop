output "shop_url" {
  description = "Public URL of the shop (AWS default DNS name). Allow 5-10 minutes after apply for the automatic install to finish."
  value       = "http://${aws_eip.app.public_dns}"
}

output "admin_url" {
  description = "Back-office login URL."
  value       = "http://${aws_eip.app.public_dns}/${var.admin_folder}"
}

output "admin_email" {
  value = var.admin_email
}

output "admin_password_command" {
  description = "Run this to print the generated admin password."
  value       = "aws ssm get-parameter --name ${aws_ssm_parameter.admin_password.name} --with-decryption --query Parameter.Value --output text --region ${var.region}"
}

output "ssm_session_command" {
  description = "Open a shell on the server without SSH."
  value       = "aws ssm start-session --target ${aws_instance.app.id} --region ${var.region}"
}

output "instance_id" {
  value = aws_instance.app.id
}

output "db_endpoint" {
  value = aws_db_instance.main.address
}
