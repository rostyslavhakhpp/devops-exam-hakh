terraform {
  required_providers {
    digitalocean = {
      source  = "digitalocean/digitalocean"
      version = "~> 2.0"
    }
  }
  backend "s3" {
    endpoints = { s3 = "https://fra1.digitaloceanspaces.com" }
    bucket                      = "hakh-tfstate-bucket"
    key                         = "exam/terraform.tfstate"
    region                      = "us-east-1"
    skip_credentials_validation = true
    skip_requesting_account_id  = true
    skip_metadata_api_check     = true
    skip_region_validation      = true
    skip_s3_checksum            = true
  }
}

variable "do_token" {}

provider "digitalocean" {
  token = var.do_token
}

resource "tls_private_key" "hakh_ssh_key" {
  algorithm = "RSA"
  rsa_bits  = 4096
}

resource "digitalocean_ssh_key" "hakh_key" {
  name       = "hakh-exam-key"
  public_key = tls_private_key.hakh_ssh_key.public_key_openssh
}

resource "local_file" "hakh_private_key" {
  content         = tls_private_key.hakh_ssh_key.private_key_pem
  filename        = pathexpand("~/.ssh/hakh_exam.pem")
  file_permission = "0600"
}

resource "digitalocean_vpc" "hakh_vpc" {
  name     = "hakh-vpc"
  region   = "fra1"
  ip_range = "10.10.10.0/24"
}


resource "digitalocean_droplet" "hakh_node" {
  name     = "hakh-node"
  region   = "fra1"
  size     = "s-2vcpu-4gb"
  image    = "ubuntu-24-04-x64"
  vpc_uuid = digitalocean_vpc.hakh_vpc.id
  ssh_keys = [digitalocean_ssh_key.hakh_key.fingerprint]

  provisioner "local-exec" {
    command = "echo '[exam_nodes]\n${self.ipv4_address} ansible_user=root ansible_ssh_private_key_file=${local_file.hakh_private_key.filename} ansible_ssh_common_args=\"-o StrictHostKeyChecking=no\"' > ../ansible/inventory.ini"
  }
}

resource "digitalocean_firewall" "hakh_firewall" {
  name        = "hakh-firewall"
  droplet_ids = [digitalocean_droplet.hakh_node.id]

  dynamic "inbound_rule" {
    for_each = ["22", "80", "443", "8000", "8001", "8002", "8003"]
    content {
      protocol         = "tcp"
      port_range       = inbound_rule.value
      source_addresses = ["0.0.0.0/0", "::/0"]
    }
  }

  outbound_rule {
    protocol              = "tcp"
    port_range            = "1-65535"
    destination_addresses = ["0.0.0.0/0", "::/0"]
  }

  outbound_rule {
    protocol              = "udp"
    port_range            = "1-65535"
    destination_addresses = ["0.0.0.0/0", "::/0"]
  }
}
