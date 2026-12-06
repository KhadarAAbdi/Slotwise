# Learning Kubernetes with Slotwise: step 1, core objects

Goal: run the API on a local cluster using a Deployment, Service, ConfigMap and Secret, and learn to inspect and break it.

## Prerequisites

- Docker Desktop (running)
- [`kind`](https://kind.sigs.k8s.io/) and [`kubectl`](https://kubernetes.io/docs/tasks/tools/), e.g. `winget install Kubernetes.kind Kubernetes.kubectl`

## Run it

```powershell
.\k8s\scripts\up.ps1
kubectl port-forward -n slotwise svc/slotwise-api 8080:80
```

Then open http://localhost:8080/health. It should answer `Healthy`.
`GET /sessions` will fail with a database error. That is expected: SQL Server and MongoDB arrive in step 2.

Tear down with `.\k8s\scripts\down.ps1`.

## What's here

| File | Teaches |
|---|---|
| `kind-config.yaml` | A 3-node local cluster |
| `manifests/00-namespace.yaml` | Namespaces |
| `manifests/10-configmap.yaml` | Non-secret config as env vars |
| `manifests/11-secret.yaml` | Secrets (base64, not encryption) |
| `manifests/20-deployment.yaml` | Deployments, ReplicaSets, Pods |
| `manifests/30-service.yaml` | Stable networking and label selectors |

Manifests are numbered so `kubectl apply -f manifests/` creates the namespace first.

## Exercises

Predict the result before you run each one.

1. **Read the chain.** `kubectl get deploy,rs,pods -n slotwise -o wide`. Which node is each pod on? Which object owns which?
2. **Self-healing.** `kubectl delete pod <name> -n slotwise`. What happens, and why? Watch with `kubectl get pods -n slotwise -w`.
3. **Scale.** `kubectl scale deploy/slotwise-api --replicas=5 -n slotwise`, then back to 2. Compare with editing `replicas` in the file and re-applying. Which is better practice?
4. **Read the logs.** `kubectl logs deploy/slotwise-api -n slotwise`. Find the correlation ID on a request line. Use `-f` and `--previous`.
5. **Look inside.** `kubectl exec -it <pod> -n slotwise -- printenv` (use `env` if `printenv` is missing). Where does each variable come from? Decode the secret: `kubectl get secret slotwise-api-secret -n slotwise -o jsonpath='{.data}'`.
6. **Load balancing.** Does the Service spread requests across pods? How could you prove it?
7. **Break it on purpose.** Change the image to `slotwise-api:nope` and apply. Use `kubectl describe pod` and `kubectl get events -n slotwise` to diagnose `ErrImagePull`. Then try `kubectl rollout undo deploy/slotwise-api -n slotwise`.
8. **Change config.** Edit the ConfigMap's log level and apply. Does the running pod notice? Why not? How do you make it pick up the change?
9. **Service discovery.** From a throwaway pod, call the API by name: `kubectl run tmp --rm -it --image=curlimages/curl -n slotwise --restart=Never -- curl http://slotwise-api/health`.

## Done when you can explain

- Why a pod is not a container, and how Deployment, ReplicaSet and Pod relate.
- How a Service finds its pods (labels and selectors) and how DNS names resolve.
- Why `imagePullPolicy: IfNotPresent` and `kind load` are needed locally.
- Why the SQL connection string is a Secret but the Mongo one is a ConfigMap, and why that split is only partly meaningful.

## Next: step 2

Probes against `/health`, resource requests and limits, SQL Server and MongoDB as StatefulSets with PersistentVolumeClaims, EF migrations as a Job, and an Ingress.
