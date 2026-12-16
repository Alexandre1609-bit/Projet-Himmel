variable "cilium_version" {
  type        = string
  description = "configured cilium version"
  default     = "1.20.5"
}


variable "argocd_version" {
  type        = string
  description = "argocd version"
  default     = "10.20.12"
}

variable "server_service_type" {
  type        = string
  description = "choose between NodePort & LoadBalancer"
  default     = "NodePort"
}
