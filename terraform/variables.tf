variable "region" {
  description = "AWS region. Must match the region used in bootstrap."
  type        = string
  default     = "eu-west-1"
}

variable "project" {
  description = "Prefix for resource names. Must match the project used in bootstrap (the pipeline role is scoped to it)."
  type        = string
  default     = "prestashop"
}

variable "vpc_cidr" {
  type    = string
  default = "10.0.0.0/16"
}

variable "public_subnet_cidr" {
  type    = string
  default = "10.0.1.0/24"
}

variable "private_subnet_cidrs" {
  description = "Two private subnets in two AZs (RDS requires a subnet group spanning two AZs)."
  type        = list(string)
  default     = ["10.0.10.0/24", "10.0.11.0/24"]
}

variable "instance_type" {
  description = "EC2 size. t3.micro is free-tier eligible in most regions; use t2.micro if your region says so."
  type        = string
  default     = "t3.micro"
}

variable "db_instance_class" {
  description = "RDS size. db.t3.micro is free-tier eligible."
  type        = string
  default     = "db.t3.micro"
}

variable "db_engine_version" {
  description = "MySQL 8.0 is now Extended Support only (paid). 8.4 is the current LTS."
  type        = string
  default     = "8.4"
}

variable "db_name" {
  type    = string
  default = "prestashop"
}

variable "db_username" {
  description = "RDS master user. 'admin' is a reserved word in RDS MySQL, so do not use it."
  type        = string
  default     = "psadmin"
}

variable "ps_version" {
  description = "PrestaShop release to install. 9.0.x supports PHP 8.1-8.4."
  type        = string
  default     = "9.0.3"
}

variable "ps_download_url" {
  description = "Override the download URL of the PrestaShop zip. Leave empty to use the GitHub release for ps_version."
  type        = string
  default     = ""
}

variable "php_version" {
  description = "PHP version package suffix on Amazon Linux 2023 (php8.3 => 8.3). Must be supported by the chosen PrestaShop release."
  type        = string
  default     = "8.3"
}

variable "shop_name" {
  description = "Shop name shown in the storefront. Avoid quotes."
  type        = string
  default     = "AWS Demo Shop"
}

variable "admin_email" {
  description = "Email used to log in to the PrestaShop back office."
  type        = string
  default     = "admin@example.com"
}

variable "admin_folder" {
  description = "Back-office URL path. Non-default on purpose (security hardening)."
  type        = string
  default     = "admin-portal"
}

variable "shop_country" {
  description = "Two-letter ISO country code for the shop."
  type        = string
  default     = "gb"
}
