#!/usr/bin/env bash
# Reads the load balancer address AWS created, puts it in .env.eks,
# rebuilds the Kubernetes secret and restarts the backend.
# Run from the project root:  bash eks/set-origin.sh
set -e

HOST=$(kubectl -n notes get svc frontend -o jsonpath='{.status.loadBalancer.ingress[0].hostname}')
if [ -z "$HOST" ]; then
  echo "The load balancer address is not ready yet. Wait 2-3 minutes and run this again."
  exit 1
fi
echo "Load balancer address: http://$HOST"

sed -i '/^FRONTEND_ORIGINS=/d;/^FRONTEND_URL=/d' .env.eks
printf '\nFRONTEND_ORIGINS=http://%s\nFRONTEND_URL=http://%s\n' "$HOST" "$HOST" >> .env.eks

kubectl -n notes delete secret notes-secrets --ignore-not-found
kubectl -n notes create secret generic notes-secrets --from-env-file=.env.eks
kubectl -n notes rollout restart deployment backend

echo
echo "Done. Wait 2-3 minutes, then open:  http://$HOST"