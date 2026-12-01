# cilium-network-policy-lab

**Live site:** [https://gerardrecinto.github.io/cilium-network-policy/](https://gerardrecinto.github.io/cilium-network-policy/)

A local kind cluster running Cilium as the CNI with kube-proxy replaced, plus a small script that proves network policies change real traffic: default deny, then an L7 rule that lets one workload send `GET /` to another and nothing else.

## Run it

Needs Docker, kind, kubectl and helm. About 4 minutes on a laptop.

```
./scripts/up.sh      # kind cluster (1 control plane, 2 workers), Cilium 1.20.4, Hubble, demo app
./scripts/test.sh    # applies the policies and checks the HTTP status codes
./scripts/down.sh
```

## What the test checks

Three pods in namespace `shop`: `backend` (nginx), `frontend` and `intruder` (curl).

| Step | Request | Expected |
|---|---|---|
| no policy | intruder GET, frontend GET | 200, 200 |
| default deny ingress | intruder GET, frontend GET | timeout, timeout |
| allow frontend GET `/` | frontend GET `/` | 200 |
| | frontend POST `/` | 403 (Cilium L7 proxy) |
| | frontend GET `/other` | 403 |
| | intruder GET `/` | timeout |

A timeout is an L3/L4 drop in the datapath. A 403 means the request reached the L7 proxy and was refused by the HTTP rule. Both show up in the output as different codes, which is the point of the lab.

## Files

- `kind-config.yaml`: no default CNI, no kube-proxy
- `manifests/policy-default-deny.yaml`: ingress deny for the namespace, host allowed so kubelet probes still pass
- `manifests/policy-frontend-to-backend.yaml`: `CiliumNetworkPolicy` with an HTTP method and path rule
- `scripts/`: `up.sh`, `test.sh`, `down.sh`

## Scope

Local only. I have run this on kind, not on a production cluster. For Cilium on AKS through Terraform see [azure-infrastructure](https://github.com/gerardrecinto/azure-infrastructure).
