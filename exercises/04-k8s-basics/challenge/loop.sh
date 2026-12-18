#!/bin/sh
# Corre DENTRO do Pod temporário: um pedido a http://vote a cada 0.1 s.
# Escreve uma linha por pedido: hora e código HTTP (000 = sem resposta).
n="${1:-400}"
i=0
while [ "$i" -lt "$n" ]; do
  code=$(curl -s -o /dev/null -m 1 -w '%{http_code}' http://vote)
  echo "$(date +%H:%M:%S) $code"
  i=$((i + 1))
  sleep 0.1
done
