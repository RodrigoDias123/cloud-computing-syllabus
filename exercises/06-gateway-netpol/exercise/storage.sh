#!/usr/bin/env bash
# Session 05: make local-path the only default StorageClass of the lab cluster.
# The default minikube provisioner creates a volume on one node without tying
# the Pod to that node; on 2 nodes a database could restart on the other node
# without its data. local-path ties the Pod to the node of its volume.
set -euo pipefail
profile="${1:-lab}"

minikube addons disable default-storageclass -p "$profile"
minikube addons enable storage-provisioner-rancher -p "$profile"
kubectl patch storageclass local-path \
  -p '{"metadata":{"annotations":{"storageclass.kubernetes.io/is-default-class":"true"}}}'
kubectl get storageclass
