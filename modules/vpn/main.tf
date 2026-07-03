data "aws_caller_identity" "current" {}

locals {
  pubkey_param = coalesce(var.pubkey_param_name, "/${var.name_prefix}/wireguard/server_public_key")
  pubkey_arn   = "arn:aws:ssm:${var.region}:${data.aws_caller_identity.current.account_id}:parameter${local.pubkey_param}"

  user_data = <<-EOT
    #!/bin/bash
    set -euo pipefail
    # Publish the WireGuard server public key to SSM so clients can be onboarded.
    export WG_SSM_PUBKEY_PARAM="${local.pubkey_param}"
    export AWS_DEFAULT_REGION="${var.region}"
    /usr/local/sbin/wg-bootstrap.sh || true
  EOT
}

########################################
# IAM role (SSM access + publish pubkey)
########################################
data "aws_iam_policy_document" "assume" {
  statement {
    actions = ["sts:AssumeRole"]
    principals {
      type        = "Service"
      identifiers = ["ec2.amazonaws.com"]
    }
  }
}

resource "aws_iam_role" "this" {
  name               = "${var.name_prefix}-vpn"
  assume_role_policy = data.aws_iam_policy_document.assume.json
  tags               = var.tags
}

resource "aws_iam_role_policy_attachment" "ssm" {
  role       = aws_iam_role.this.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore"
}

data "aws_iam_policy_document" "pubkey" {
  statement {
    actions   = ["ssm:PutParameter"]
    resources = [local.pubkey_arn]
  }
}

resource "aws_iam_role_policy" "pubkey" {
  name   = "${var.name_prefix}-vpn-pubkey"
  role   = aws_iam_role.this.id
  policy = data.aws_iam_policy_document.pubkey.json
}

resource "aws_iam_instance_profile" "this" {
  name = "${var.name_prefix}-vpn"
  role = aws_iam_role.this.name
  tags = var.tags
}

########################################
# VPN instance + EIP
########################################
resource "aws_instance" "this" {
  ami                    = var.ami_id
  instance_type          = var.instance_type
  subnet_id              = var.subnet_id
  vpc_security_group_ids = var.security_group_ids
  iam_instance_profile   = aws_iam_instance_profile.this.name
  user_data              = local.user_data

  # A VPN gateway forwards traffic for other addresses.
  source_dest_check = false

  metadata_options {
    http_endpoint = "enabled"
    http_tokens   = "required"
  }

  root_block_device {
    volume_size           = var.root_volume_size
    volume_type           = "gp3"
    encrypted             = true
    delete_on_termination = true
  }

  tags = merge(var.tags, { Name = "${var.name_prefix}-vpn" })
}

resource "aws_eip" "this" {
  domain = "vpc"
  tags   = merge(var.tags, { Name = "${var.name_prefix}-vpn" })
}

resource "aws_eip_association" "this" {
  instance_id   = aws_instance.this.id
  allocation_id = aws_eip.this.id
}
