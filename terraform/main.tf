terraform {
  required_providers {
    libvirt = {
      source  = "dmacvicar/libvirt"
      version = "0.8.3"
    }
  }
}

provider "libvirt" {
  uri = var.libvirt_uri
}

resource "libvirt_volume" "disk" {
  name             = "${var.vm_name}.qcow2"
  pool             = "default"
  base_volume_name = var.base_volume_name
  base_volume_pool = "default"
  size             = 10 * 1024 * 1024 * 1024
}

resource "libvirt_cloudinit_disk" "init" {
  name      = "${var.vm_name}-init.iso"
  pool      = "default"
  user_data = <<-EOF
    #cloud-config
    users:
      - name: ubuntu
        sudo: ALL=(ALL) NOPASSWD:ALL
        shell: /bin/bash
        ssh_authorized_keys:
          - ${jsonencode(trimspace(file(pathexpand(var.public_key_path))))}
    ssh_publish_hostkeys:
      enabled: false
    runcmd:
      - [sh, -c, 'printf "HOMEWORK_GUEST_HOST_KEY "; cat /etc/ssh/ssh_host_ed25519_key.pub' ]
  EOF
}

resource "libvirt_domain" "vm1" {
  name      = var.vm_name
  memory    = 1024
  vcpu      = 1
  running   = var.start_guest
  cloudinit = libvirt_cloudinit_disk.init.id

  disk {
    volume_id = libvirt_volume.disk.id
  }

  network_interface {
    network_name = "default"
  }

  console {
    type        = "pty"
    target_port = "0"
  }
}

output "ip" {
  value = libvirt_domain.vm1.network_interface[0].addresses
}
