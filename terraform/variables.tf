variable "web_count" {
  description = "Nombre de serveurs web à créer"
  type        = number
  default     = 2

  validation {
    condition     = var.web_count >= 1 && var.web_count <= 5 && floor(var.web_count) == var.web_count
    error_message = "web_count doit être un nombre entier entre 1 et 5."
  }
}

variable "lb_port" {
  description = "Port du load balancer sur mon PC"
  type        = number
  default     = 8080
}

variable "subnet" {
  description = "Plage d'adresses du réseau privé (un /24)"
  type        = string
  default     = "172.30.0.0/24"
}
