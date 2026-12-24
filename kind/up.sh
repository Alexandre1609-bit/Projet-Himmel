#!/bin/bash
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"

cilium_version="1.20.5"
kyverno_version=$(yq -r '.spec.source.targetRevision // (.spec.sources[] | select(.chart) | .targetRevision)? // empty' "k8s/apps/kyverno.yaml")
prometheus_crds_version="33.0.2"

if [[ -z "$kyverno_version" ]]; then
        echo "error: unknown version" >&2
        exit 1
fi

#Crée le cluster kind à partir du fichier de configuration
kind create cluster --config kind/kind-config.yaml

#Installation des CRDs gateway-api pour que Cilium puisse les utiliser
kubectl apply -f https://github.com/kubernetes-sigs/gateway-api/releases/download/v1.1.0/experimental-install.yaml

#Installation de Cilium
helm repo add cilium https://helm.cilium.io/
kubectl wait --for=condition=established --timeout=40s crd/gateways.gateway.networking.k8s.io && helm install cilium cilium/cilium --version "$cilium_version" -n kube-system -f kind/cilium-values.yaml
kubectl wait --for=condition=Ready --timeout=300s nodes --all

#Installation de la chart Kyverno dans son namespace dédié avec la même version que sur la prod
helm repo add kyverno https://kyverno.github.io/kyverno/
helm install kyverno kyverno/kyverno --version "$kyverno_version" -n kyverno --create-namespace --wait --timeout=600s --set features.policyExceptions.enabled=true --set features.policyExceptions.namespace='kyverno'

#Création des namespaces
kubectl apply -f 'k8s/manifests/*/*-ns.yaml'

#Application des policies Kyverno
kubectl apply -f k8s/manifests/kyverno/

#Installation des CRDs Prometheus suivant la version de l'application
helm repo add prometheus-community https://prometheus-community.github.io/helm-charts
kubectl wait --for=jsonpath='{.status.phase}=Active' --timeout=30s namespace/prometheus && helm install prometheus-operator-crds prometheus-community/prometheus-operator-crds --version "$prometheus_crds_version" -n prometheus

#Création d'un faux secret en remplaçement du sealed secret de la prod
kubectl create secret generic dns-key --from-literal=token=blabla -n network

#Création du dossier sur un worker pour le PV de l'application nginx
docker exec test-cluster-worker mkdir -p /mnt/data/nginx

#Exclusion des manifests Cert-manager, Sealed-Secret et de l'application nginx d'origine
find k8s/manifests -name '*.yaml' \
  -not -path 'k8s/manifests/cert-manager/*' \
  -not -path 'k8s/manifests/secrets/*' \
  -not -path 'k8s/manifests/nginx/app.yaml' \
  | xargs -I{} kubectl apply -f {}

#Application du manifest de l'app nginx adapté
kubectl apply -f kind/nginx-app-modified.yaml

kubectl wait --for=condition=Available deployment -l app=nginx --timeout=120s -n nginx
