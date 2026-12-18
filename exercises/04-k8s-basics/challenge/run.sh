#!/usr/bin/env bash
# Uma medição: põe o vote em 1.0 com o manifesto dado, arranca o loop de pedidos,
# atualiza para 2.0 a meio e conta os pedidos falhados.
#   ./run.sh vote-default.yaml
set -euo pipefail
cd "$(dirname "$0")"
manifest="$1"
ns=ch04
name="loop-$(basename "$manifest" .yaml)"

kubectl create namespace "$ns" --dry-run=client -o yaml | kubectl apply -f - >/dev/null
kubectl apply -n "$ns" -f service.yaml -f "$manifest" >/dev/null
kubectl rollout status -n "$ns" deployment/vote --timeout=120s >/dev/null
kubectl delete pod -n "$ns" "$name" --ignore-not-found >/dev/null

kubectl run -n "$ns" "$name" --restart=Never --image=curlimages/curl:8.23.0 \
  --command -- sh -c "$(cat loop.sh)" loop 400 >/dev/null
kubectl wait -n "$ns" --for=condition=Ready "pod/$name" --timeout=60s >/dev/null
sleep 5

start=$(date +%s)
kubectl set image -n "$ns" deployment/vote vote=vote:2.0 >/dev/null
kubectl rollout status -n "$ns" deployment/vote --timeout=180s >/dev/null
echo "rollout para 2.0 demorou $(( $(date +%s) - start )) s"

kubectl wait -n "$ns" --for=jsonpath='{.status.phase}'=Succeeded "pod/$name" --timeout=180s >/dev/null
kubectl logs -n "$ns" "$name" > "results-$(basename "$manifest" .yaml).txt"
kubectl delete pod -n "$ns" "$name" >/dev/null

total=$(wc -l < "results-$(basename "$manifest" .yaml).txt")
failed=$(grep -vc ' 200$' "results-$(basename "$manifest" .yaml).txt" || true)
echo "$manifest: $total pedidos, $failed falhados"
grep -v ' 200$' "results-$(basename "$manifest" .yaml).txt" | awk '{print $2}' | sort | uniq -c || true
