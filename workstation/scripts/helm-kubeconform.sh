#!/bin/bash
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"

kube_version="1.31.14"
prefix='$values/'

for file in k8s/apps/*.yaml; do
	version=$(yq -r '.spec.source.targetRevision // (.spec.sources[] | select(.chart) | .targetRevision)? // empty' "$file")
	repo=$(yq -r '.spec.source.repoURL // (.spec.sources[] | select(.chart) | .repoURL)? // empty' "$file")
	chart=$(yq -r '.spec.source.chart // (.spec.sources[] | select(.chart) | .chart)? // empty' "$file")
	values_file=$(yq -r '.spec.source.helm.valueFiles[0] // (.spec.sources[] | select(.chart) | .helm.valueFiles[0])? // empty' "$file") #NB: [0] ne prends que le premier fichier de values
	values_inline=$(yq -r '.spec.source.helm.values // (.spec.sources[] | select(.chart) | .helm.values)? // empty' "$file")
	name=$(yq -r '.metadata.name' "$file")

	 if [[ -z "$chart" ]]; then
        continue
    fi

	args=(template "$name")

    if [[ "$repo" == https://* ]]; then
          args+=("$chart" --repo "$repo")
      else
          args+=("oci://$repo/$chart")
      fi

      args+=(--version "$version" --kube-version "$kube_version")

      if [[ -n "$values_file" ]]; then
          args+=(-f "${values_file#"$prefix"}")
      fi

      helm "${args[@]}" > /dev/null



	#echo "repo=$repo chart=$chart version=$version values_file=$values_file"
	#echo "values_inline=$values_inline"
done



#➜  homelab-k8s git:(main) ✗ helm template prometheus prometheus-community/kube-prometheus-stack --kube-version $kube-verison --version $version
