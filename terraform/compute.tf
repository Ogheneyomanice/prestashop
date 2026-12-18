# -----------------------------------------------------------------------------
# Compute: one EC2 instance with PrestaShop installed directly on it
# (Apache + PHP-FPM, installed by the boot script), plus an Elastic IP.
# The Elastic IP gives a stable AWS default DNS name
# (ec2-x-x-x-x.<region>.compute.amazonaws.com). PrestaShop stores its domain in
# the database at install time, so the address must never change.
# -----------------------------------------------------------------------------

locals {
  ps_download_url = var.ps_download_url != "" ? var.ps_download_url : "https://github.com/PrestaShop/PrestaShop/releases/download/${var.ps_version}/prestashop_${var.ps_version}.zip"
}

data "aws_ssm_parameter" "al2023_ami" {
  name = "/aws/service/ami-amazon-linux-latest/al2023-ami-kernel-default-x86_64"
}

# Allocated first (not yet attached) so its address can be passed to user_data
# without creating a dependency cycle with the instance.
resource "aws_eip" "app" {
  domain = "vpc"

  tags = { Name = "${var.project}-eip" }

  depends_on = [aws_internet_gateway.main]
}

resource "aws_instance" "app" {
  ami                         = data.aws_ssm_parameter.al2023_ami.value
  instance_type               = var.instance_type
  subnet_id                   = aws_subnet.public.id
  vpc_security_group_ids      = [aws_security_group.app.id]
  iam_instance_profile        = aws_iam_instance_profile.app.name
  associate_public_ip_address = true

  user_data_replace_on_change = true
  user_data = templatefile("${path.module}/user_data.sh.tftpl", {
    region               = var.region
    public_ip            = aws_eip.app.public_ip
    public_dns           = aws_eip.app.public_dns
    db_host              = aws_db_instance.main.address
    db_name              = var.db_name
    db_user              = var.db_username
    db_password_param    = aws_ssm_parameter.db_password.name
    admin_password_param = aws_ssm_parameter.admin_password.name
    admin_email          = var.admin_email
    admin_folder         = var.admin_folder
    shop_country         = var.shop_country
    shop_name            = var.shop_name
    php_version          = var.php_version
    ps_download_url      = local.ps_download_url
  })

  metadata_options {
    http_endpoint = "enabled"
    http_tokens   = "required" # IMDSv2 only
  }

  root_block_device {
    volume_type = "gp3"
    volume_size = 20 # free tier allows up to 30 GB of EBS
    encrypted   = true
  }

  tags = { Name = "${var.project}-app" }

  lifecycle {
    # The AMI parameter always points at the newest image; do not rebuild the
    # server (and re-install the shop) every time Amazon publishes a new AMI.
    ignore_changes = [ami]
  }
}

resource "aws_eip_association" "app" {
  instance_id   = aws_instance.app.id
  allocation_id = aws_eip.app.id
}
