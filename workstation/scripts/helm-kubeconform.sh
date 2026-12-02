#!/bin/bash
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"

kube_version="1.31.0"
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
	echo "== $name"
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

      if [[ -n "$values_inline"  ]]; then
           helm "${args[@]}" -f <(printf '%s' "$values_inline") | kubeconform -strict -kubernetes-version 1.31.0 -summary -skip CustomResourceDefinition -schema-location default -schema-location 'https://raw.githubusercontent.com/datreeio/CRDs-catalog/main/{{.Group}}/{{.ResourceKind}}_{{.ResourceAPIVersion}}.json'
        else
           helm "${args[@]}" | kubeconform -strict -kubernetes-version 1.31.0 -summary -skip CustomResourceDefinition -schema-location default -schema-location 'https://raw.githubusercontent.com/datreeio/CRDs-catalog/main/{{.Group}}/{{.ResourceKind}}_{{.ResourceAPIVersion}}.json'
		fi
done
