#!/usr/bin/env bash
# Envia N pedidos (por omissão 200) a vote.localhost através do Gateway e conta
# quantos foram respondidos por cada versão. Precisa do port-forward na porta 18081:
#   kubectl -n envoy-gateway-system port-forward "$svc" 18081:80
n="${1:-200}"
for _ in $(seq 1 "$n"); do
  curl -s -H 'Host: vote.localhost' http://localhost:18081/ | grep -o 'Version [0-9.]*' || echo "falhou"
done | sort | uniq -c
