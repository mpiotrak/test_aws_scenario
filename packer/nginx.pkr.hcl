# Golden AMI: nginx web tier.
#   Validate: packer validate packer/
#   Build:    packer build -only='amazon-ebs.nginx' packer/
source "amazon-ebs" "nginx" {
  region        = var.region
  instance_type = var.instance_type
  source_ami    = data.amazon-ami.al2023_arm64.id
  ssh_username  = var.ssh_username
  ami_name      = "${var.project}-nginx-${local.timestamp}"

  # Boot volume: encrypted gp3.
  launch_block_device_mappings {
    device_name           = "/dev/xvda"
    volume_type           = "gp3"
    volume_size           = 8
    delete_on_termination = true
    encrypted             = true
  }

  # Require IMDSv2 on the temporary build instance.
  metadata_options {
    http_tokens                 = "required"
    http_endpoint               = "enabled"
    http_put_response_hop_limit = 1
  }

  tags = merge(local.common_tags, {
    Name = "${var.project}-nginx"
    Role = "nginx"
  })
  snapshot_tags = merge(local.common_tags, { Role = "nginx" })
}

build {
  name    = "nginx"
  sources = ["source.amazon-ebs.nginx"]

  provisioner "ansible" {
    playbook_file    = "${path.root}/../ansible/playbooks/nginx.yml"
    galaxy_file      = "${path.root}/../ansible/requirements.yml"
    use_proxy        = false
    ansible_env_vars = ["ANSIBLE_CONFIG=${path.root}/../ansible/ansible.cfg"]
  }

  post-processor "manifest" {
    output     = "manifest.json"
    strip_path = true
  }
}
