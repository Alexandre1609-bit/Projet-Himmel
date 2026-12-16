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
