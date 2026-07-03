# Golden AMI: WireGuard VPN server.
#   Validate: packer validate packer/
#   Build:    packer build -only='amazon-ebs.vpn' packer/
source "amazon-ebs" "vpn" {
  region        = var.region
  instance_type = "t4g.nano"
  source_ami    = data.amazon-ami.al2023_arm64.id
  ssh_username  = var.ssh_username
  ami_name      = "${var.project}-vpn-${local.timestamp}"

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
    Name = "${var.project}-vpn"
    Role = "vpn"
  })
  snapshot_tags = merge(local.common_tags, { Role = "vpn" })
}

build {
  name    = "vpn"
  sources = ["source.amazon-ebs.vpn"]

  provisioner "ansible" {
    playbook_file = "${path.root}/../ansible/playbooks/wireguard.yml"
    galaxy_file   = "${path.root}/../ansible/requirements.yml"
    use_proxy     = false
    # Enable the tunnel at boot but don't start it during the bake (it starts on
    # first real launch, once wg-bootstrap has generated the config).
    extra_arguments  = ["--extra-vars", "wireguard_start_service=false"]
    ansible_env_vars = ["ANSIBLE_CONFIG=${path.root}/../ansible/ansible.cfg"]
  }

  post-processor "manifest" {
    output     = "manifest.json"
    strip_path = true
  }
}
