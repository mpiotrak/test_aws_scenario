# Golden AMI: Node.js app tier.
#   Validate: packer validate packer/
#   Build:    packer build -only='amazon-ebs.node' packer/
source "amazon-ebs" "node" {
  region        = var.region
  instance_type = var.instance_type
  source_ami    = data.amazon-ami.al2023_arm64.id
  ssh_username  = var.ssh_username
  ami_name      = "${var.project}-node-${local.timestamp}"

  launch_block_device_mappings {
    device_name           = "/dev/xvda"
    volume_type           = "gp3"
    volume_size           = 8
    delete_on_termination = true
    encrypted             = true
  }

  metadata_options {
    http_tokens                 = "required"
    http_endpoint               = "enabled"
    http_put_response_hop_limit = 1
  }

  tags = merge(local.common_tags, {
    Name = "${var.project}-node"
    Role = "node"
  })
  snapshot_tags = merge(local.common_tags, { Role = "node" })
}

build {
  name    = "node"
  sources = ["source.amazon-ebs.node"]

  provisioner "ansible" {
    playbook_file    = "${path.root}/../ansible/playbooks/nodejs.yml"
    galaxy_file      = "${path.root}/../ansible/requirements.yml"
    use_proxy        = false
    ansible_env_vars = ["ANSIBLE_CONFIG=${path.root}/../ansible/ansible.cfg"]
  }

  post-processor "manifest" {
    output     = "manifest.json"
    strip_path = true
  }
}
