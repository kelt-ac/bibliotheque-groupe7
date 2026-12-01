#!/bin/sh
# Test de fumee : verifie l'application deployee dans Kubernetes
set -e 
NS=${1:-biblio}

echo "1/4 : sante du backend via le Service api"
kubectl exec -n "$NS" deploy/frontend -- wget -qO- http://api:8080/actuator/health | grep -q UP

echo "2/4 : chaine complete nginx -> api -> MySQL"
kubectl exec -n "$NS" deploy/frontend -- wget -q -O /dev/null http://127.0.0.1/api/books

echo "3/4 : page d'accueil"
kubectl exec -n "$NS" deploy/frontend -- wget -q -O /dev/null http://127.0.0.1/

echo "4/4 : metriques Prometheus exposees"
kubectl exec -n "$NS" deploy/frontend -- wget -qO- http://api:8080/actuator/prometheus | grep -q jvm_memory_used_bytes

echo "smoke test OK"
