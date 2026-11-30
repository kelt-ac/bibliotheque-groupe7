#!/bin/bash
# Regenere /etc/nagios4/k8s.kubeconfig (lecture seule, jeton de 72 h)
set -e
DEST=/etc/nagios4/k8s.kubeconfig
TOKEN=$(kubectl -n monitoring create token nagios --duration=72h)
SERVER=$(kubectl config view --minify -o jsonpath='{.clusters[0].cluster.server}')
CA=$(kubectl config view --minify -o jsonpath='{.clusters[0].cluster.certificate-authority}')
TMP=$(mktemp)
kubectl config set-cluster biblio --server="$SERVER" \
  --certificate-authority="$CA" --embed-certs=true --kubeconfig="$TMP" >/dev/null
kubectl config set-credentials nagios --token="$TOKEN" --kubeconfig="$TMP" >/dev/null
kubectl config set-context biblio --cluster=biblio --user=nagios \
  --namespace=biblio --kubeconfig="$TMP" >/dev/null
kubectl config use-context biblio --kubeconfig="$TMP" > /dev/null
sudo install -o nagios -g nagios -m 600 "$TMP" "$DEST"
rm -f "$TMP"
echo "kubeconfig Nagios regenere ($SERVER)"