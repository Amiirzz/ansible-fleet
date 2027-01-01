output "site_url" {
  description = "Adresse du site (load balancer)"
  value       = "http://localhost:${var.lb_port}"
}

output "web_urls" {
  description = "Adresse directe de chaque serveur web"
  value       = { for name, node in local.web : name => "http://localhost:${node.port}" }
}
