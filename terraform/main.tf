
provider "kubernetes" {
  config_path    = "~/.kube/config" #Config k8s locale
  config_context = "kubernetes-admin@kubernetes"

}

provider "helm" {
  kubernetes = {
    config_path    = "~/.kube/config"
    config_context = "kubernetes-admin@kubernetes"
  }
}

module "cilium" {
  source = "./modules/cilium"
}


module "argocd" {
  source              = "./modules/argocd"
  server_service_type = var.server_service_type
}
