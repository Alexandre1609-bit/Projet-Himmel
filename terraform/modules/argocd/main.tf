resource "helm_release" "argocd" {
  name       = "argocd"
  repository = "https://argoproj.github.io/argo-helm"
  chart      = "argo-cd"
  version    = "10.20.13"
  namespace  = "argocd"
  set = [{
    name  = "server.service.type"
    value = var.server_service_type
    },
    {
      name  = "configs.cm.kube-version"
      value = "1.31"
  }]

  create_namespace = true
}
