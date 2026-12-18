variable "region" {
  description = "AWS region for everything (state bucket, app, database)."
  type        = string
  default     = "eu-west-1"
}

variable "project" {
  description = "Short name used as a prefix for resource names. Lowercase letters, digits and hyphens only."
  type        = string
  default     = "prestashop"
}

variable "github_org" {
  description = "Your GitHub username or organisation that owns the repo, e.g. \"janedoe\"."
  type        = string
}

variable "github_repo" {
  description = "The GitHub repository name, e.g. \"prestashop-aws\"."
  type        = string
}

variable "create_oidc_provider" {
  description = "Set to false if this AWS account already has the GitHub OIDC provider (token.actions.githubusercontent.com)."
  type        = bool
  default     = true
}
