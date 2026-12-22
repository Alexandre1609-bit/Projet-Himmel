terraform {
  required_version = ">= 1.14.0"

  required_providers {

    kubernetes = {
      source  = "hashicorp/kubernetes"
      version = "~>3.0.1"
    }

    helm = {
      source  = "hashicorp/helm"
      version = "~> 3.3.0"
    }
  }
}
