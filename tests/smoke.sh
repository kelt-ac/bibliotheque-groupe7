#!/bin/sh
# Test de fumee : verifie l'application deployee dans Kubernetes
set -e 
NS=${1:-biblio}

echo "1/3 : sante du backend via le Service api"
kubectl exec -n "$NS" deploy/frontend -- wget -qO- http://api:8080/actuator/health | grep -q UP

echo "2/3 : chaine complete nginx -> api -> MySQL"
kubectl exec -n "$NS" deploy/frontend -- wget -q -O /dev/null http://127.0.0.1/api/books

echo "3/3 : page d'accueil"
kubectl exec -n "$NS" deploy/frontend -- wget -q -O /dev/null http://127.0.0.1/

echo "smoke test OK"
