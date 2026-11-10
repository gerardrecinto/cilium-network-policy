#!/usr/bin/env bash
set -euo pipefail
CILIUM_VERSION="${CILIUM_VERSION:-1.20.4}"
cd "$(dirname "$0")/.."

kind create cluster --name cilium-lab --config kind-config.yaml
helm repo add cilium https://helm.cilium.io >/dev/null
helm repo update cilium >/dev/null
helm upgrade --install cilium cilium/cilium --version "$CILIUM_VERSION" \
  --namespace kube-system \
  --set kubeProxyReplacement=true \
  --set k8sServiceHost=cilium-lab-control-plane \
  --set k8sServicePort=6443 \
  --set hubble.enabled=true \
  --set hubble.relay.enabled=true \
  --set ipam.mode=kubernetes \
  --wait --timeout 6m
kubectl apply -f manifests/app.yaml
kubectl -n shop rollout status deploy/backend deploy/frontend deploy/intruder --timeout=3m
