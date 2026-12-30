#!/usr/bin/env sh
# Build every kustomization and check the result against its schemas.
set -eu
cd "$(dirname "$0")/.."

tmp=$(mktemp -d)
out="$tmp/build.yaml"
trap 'rm -rf "$tmp"' EXIT

check() {
  kubeconform -strict -summary \
    -schema-location 'https://raw.githubusercontent.com/yannh/kubernetes-json-schema/d1c4696e4196b30341bd6831f1eaead0585ce936/{{.NormalizedKubernetesVersion}}-standalone{{.StrictSuffix}}/{{.ResourceKind}}{{.KindSuffix}}.json' \
    -schema-location 'https://raw.githubusercontent.com/datreeio/CRDs-catalog/30883252474b5f2f5eba6a187d7bdc40da0678da/{{.Group}}/{{.ResourceKind}}_{{.ResourceAPIVersion}}.json' \
    "$@"
}

for dir in infrastructure/controllers; do
  kustomize build "$dir" > "$out"
  check "$out"
done

check clusters/*/*.yaml
