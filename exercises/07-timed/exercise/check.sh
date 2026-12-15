#!/usr/bin/env bash
# Verifica os 8 temas do exercício 07 no namespace "timed".
# É uma verificação própria: NÃO é o script do formador nem gera o result.txt.
#   ./exercises/07-timed/exercise/check.sh
set -uo pipefail
ns=timed
pass=0
total=0

k() { kubectl -n "$ns" "$@"; }
check() { # $1 descrição, $2 obtido, $3 esperado
  total=$((total + 1))
  if [ "$2" = "$3" ]; then
    pass=$((pass + 1))
    echo "ok    $1 ($2)"
  else
    echo "FAIL  $1: obtido '$2', esperado '$3'"
  fi
}
rcli() { k exec deploy/redis -- sh -c "REDISCLI_AUTH=\"\$REDIS_PASSWORD\" redis-cli $1" 2>/dev/null; }
# Código de saída do curl num Pod temporário sem labels da app.
probe() { # $1 namespace, resto: argumentos do curl
  local n="$1"; shift
  kubectl run "probe-$RANDOM" -n "$n" --rm -i --restart=Never --quiet \
    --image=curlimages/curl:8.23.0 --command -- \
    sh -c 'curl -s -o /dev/null -m 4 "$@"; echo "rc=$?"' sh "$@" 2>/dev/null | grep -o 'rc=[0-9]*'
}

check "1 Deployment: réplicas prontas" "$(k get deploy web -o jsonpath='{.status.readyReplicas}')" 3
check "2 Service: endpoints" "$(k get endpointslice -l kubernetes.io/service-name=web -o jsonpath='{range .items[*].endpoints[*]}x{end}' | wc -c | tr -d ' ')" 3
check "3 Rollback: imagem atual" "$(k get deploy web -o jsonpath='{.spec.template.spec.containers[0].image}')" nginx:1.30.6-alpine
check "3 Rollback: revisões no histórico" "$(k get rs -l app=web -o name | wc -l | tr -d ' ')" 2
check "4 ConfigMap: variável no Pod" "$(k exec deploy/web -- printenv REDIS_HOST)" redis
check "4 Secret: password presente no Pod" "$(k exec deploy/web -- sh -c '[ -n "$REDIS_PASSWORD" ] && echo sim')" sim
check "5 Probes: readiness e liveness" "$(k get deploy web -o jsonpath='{.spec.template.spec.containers[0].readinessProbe.httpGet.path}{.spec.template.spec.containers[0].livenessProbe.httpGet.path}')" //
check "5 Limits: memória" "$(k get deploy web -o jsonpath='{.spec.template.spec.containers[0].resources.limits.memory}')" 64Mi

value="v$RANDOM"
rcli "set prova $value" >/dev/null
before="$(k get pod -l app=redis -o jsonpath='{.items[0].metadata.name}')"
k delete pod "$before" >/dev/null
k rollout status deploy/redis --timeout=120s >/dev/null
after="$(k get pod -l app=redis -o jsonpath='{.items[0].metadata.name}')"
check "6 PVC: o Pod do Redis foi substituído" "$([ "$before" != "$after" ] && echo sim)" sim
check "6 PVC: o valor sobreviveu" "$(rcli 'get prova')" "$value"

svc="$(kubectl get svc -n envoy-gateway-system \
  -l gateway.envoyproxy.io/owning-gateway-name=timed,gateway.envoyproxy.io/owning-gateway-namespace=$ns \
  -o jsonpath='{.items[0].metadata.name}')"
check "7 HTTPRoute: web.localhost pelo Gateway" "$(probe default -f -H 'Host: web.localhost' "http://$svc.envoy-gateway-system")" rc=0

check "8 NetworkPolicy: web chega ao redis" "$(k exec deploy/web -- sh -c 'nc -z -w 4 redis 6379 && echo sim')" sim
check "8 NetworkPolicy: outro Pod não chega ao redis" "$(probe $ns telnet://redis:6379)" rc=28
check "8 NetworkPolicy: outro Pod não chega ao web" "$(probe $ns http://web)" rc=28

echo "$pass de $total verificações certas"
[ "$pass" -eq "$total" ]
