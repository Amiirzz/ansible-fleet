locals {
  root      = abspath("${path.module}/..")
  http_port = 80

  web = {
    for i in range(1, var.web_count + 1) : "web${i}" => {
      ip   = cidrhost(var.subnet, 10 + i)
      port = 8080 + i
    }
  }

  lb = {
    lb = {
      ip   = cidrhost(var.subnet, 10)
      port = var.lb_port
    }
  }

  nodes = merge(local.web, local.lb)
}

resource "terraform_data" "image" {
  for_each = toset(["control", "node"])

  triggers_replace = sha256(join("", [
    for f in sort(fileset("${local.root}/${each.key}", "**")) : filesha256("${local.root}/${each.key}/${f}")
  ]))

  provisioner "local-exec" {
    working_dir = local.root
    command     = "docker build -t ansible-fleet-${each.key}:latest ${each.key}"
  }
}

resource "docker_network" "fleet" {
  name = "ansible-fleet"

  ipam_config {
    subnet  = var.subnet
    gateway = cidrhost(var.subnet, 1)
  }
}

resource "docker_volume" "ssh_private" {
  name = "ansible-fleet-ssh-private"
}

resource "docker_volume" "ssh_public" {
  name = "ansible-fleet-ssh-public"
}

resource "docker_container" "control" {
  name     = "control"
  hostname = "control"
  image    = "ansible-fleet-control:latest"
  init     = true
  restart  = "unless-stopped"

  env         = ["ANSIBLE_CONFIG=/ansible/ansible.cfg"]
  working_dir = "/ansible"

  networks_advanced {
    name         = docker_network.fleet.name
    ipv4_address = cidrhost(var.subnet, 5)
  }

  volumes {
    host_path      = "${local.root}/ansible"
    container_path = "/ansible"
  }

  volumes {
    host_path      = "${local.root}/tests"
    container_path = "/tests"
    read_only      = true
  }

  volumes {
    volume_name    = docker_volume.ssh_private.name
    container_path = "/keys"
  }

  volumes {
    volume_name    = docker_volume.ssh_public.name
    container_path = "/keys-public"
  }

  depends_on = [terraform_data.image]

  lifecycle {
    replace_triggered_by = [terraform_data.image["control"]]
  }
}

resource "docker_container" "node" {
  for_each = local.nodes

  name     = each.key
  hostname = each.key
  image    = "ansible-fleet-node:latest"
  init     = true
  restart  = "unless-stopped"

  networks_advanced {
    name         = docker_network.fleet.name
    ipv4_address = each.value.ip
  }

  ports {
    internal = local.http_port
    external = each.value.port
    ip       = "127.0.0.1"
  }

  volumes {
    volume_name    = docker_volume.ssh_public.name
    container_path = "/keys-public"
    read_only      = true
  }

  depends_on = [terraform_data.image]

  lifecycle {
    replace_triggered_by = [terraform_data.image["node"]]
  }
}

resource "local_file" "inventory" {
  filename        = "${local.root}/ansible/inventory.ini"
  file_permission = "0644"
  content = templatefile("${path.module}/inventory.ini.tftpl", {
    web       = local.web
    lb        = local.lb
    http_port = local.http_port
  })
}
