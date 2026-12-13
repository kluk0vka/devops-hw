set -eu
kubectl get nodes
kubectl apply -f https://github.com/cert-manager/cert-manager/releases/download/v1.20.0/cert-manager.yaml
helm upgrade --install cnpg cloudnative-pg --repo https://cloudnative-pg.github.io/charts --version 0.30.0 -n cnpg-system --create-namespace --set fullnameOverride=cnpg-controller-manager --wait
kubectl rollout status -n cert-manager deployment/cert-manager-webhook
kubectl apply --server-side -f https://github.com/cloudnative-pg/plugin-barman-cloud/releases/download/v0.15.1/manifest.yaml
kubectl rollout status -n cnpg-system deployment/barman-cloud
kubectl create namespace cats --dry-run=client -o yaml | kubectl apply -f -
if ! kubectl -n cats get secret storage-auth >/dev/null 2>&1; then
  password=$(openssl rand -hex 24)
  printf 'MINIO_ROOT_USER=catsstore\nMINIO_ROOT_PASSWORD=%s\n' "$password" | kubectl -n cats create secret generic storage-auth --from-env-file=/dev/stdin
fi
kubectl -n cats apply -f minio.yaml
kubectl -n cats wait --for=condition=complete job/create-bucket --timeout=300s
kubectl -n cats apply -f db.yaml
kubectl -n cats wait --for=condition=Ready cluster/cats-db --timeout=900s
helm upgrade --install cats chart -n cats --wait
kubectl -n cats apply -f backup.yaml
