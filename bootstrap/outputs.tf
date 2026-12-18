output "state_bucket" {
  description = "Put this in GitHub repo variable TF_STATE_BUCKET and in terraform/backend.hcl."
  value       = aws_s3_bucket.state.id
}

output "github_actions_role_arn" {
  description = "Put this in GitHub repo variable AWS_ROLE_ARN."
  value       = aws_iam_role.github_actions.arn
}

output "region" {
  description = "Put this in GitHub repo variable AWS_REGION."
  value       = var.region
}
