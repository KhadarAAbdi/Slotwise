# Creates the local kind cluster (if needed), builds the API image, loads it into the cluster and applies the manifests.
# Run from anywhere: .\k8s\scripts\up.ps1
$ErrorActionPreference = 'Stop'

$repoRoot = Resolve-Path (Join-Path $PSScriptRoot '..\..')
$k8sDir = Join-Path $repoRoot 'k8s'
$cluster = 'slotwise'
$image = 'slotwise-api:dev'

foreach ($tool in 'docker', 'kind', 'kubectl') {
    if (-not (Get-Command $tool -ErrorAction SilentlyContinue)) {
        throw "'$tool' was not found on PATH. Install it first (see k8s/README.md)."
    }
}

if ((kind get clusters) -notcontains $cluster) {
    Write-Host "Creating kind cluster '$cluster'..."
    kind create cluster --config (Join-Path $k8sDir 'kind-config.yaml')
} else {
    Write-Host "kind cluster '$cluster' already exists."
}

Write-Host "Building $image..."
docker build -t $image $repoRoot

# kind nodes are containers with their own image store, so the image must be copied in explicitly.
Write-Host "Loading $image into the cluster..."
kind load docker-image $image --name $cluster

Write-Host 'Applying manifests...'
kubectl config use-context "kind-$cluster" | Out-Null
kubectl apply -f (Join-Path $k8sDir 'manifests')

# After rebuilding the image, the tag is unchanged so Kubernetes would not notice. Restart to pick it up.
kubectl rollout restart deployment/slotwise-api -n slotwise | Out-Null
kubectl rollout status deployment/slotwise-api -n slotwise --timeout=120s

Write-Host ''
Write-Host 'Done. Try: kubectl port-forward -n slotwise svc/slotwise-api 8080:80'
Write-Host 'Then open http://localhost:8080/health'
