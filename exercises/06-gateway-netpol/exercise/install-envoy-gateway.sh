#!/usr/bin/env bash
# Session 06: install Envoy Gateway with Helm, at a fixed chart version.
set -euo pipefail
version="${1:-v1.9.3}"

helm install eg oci://docker.io/envoyproxy/gateway-helm \
  --version "$version" \
  --namespace envoy-gateway-system --create-namespace \
  --wait --timeout 5m

helm list -n envoy-gateway-system
kubectl get pods -n envoy-gateway-system
