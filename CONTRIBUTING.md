# Contributing

Open a pull request against `main`. CI must pass:

| Check | Verifies |
|---|---|
| `manifests` | the manifests build and match their schemas |
| `secrets` | no secret appears in the Git history |

## Validating manifests

With `kustomize` and `kubeconform` installed:

```sh
scripts/validate.sh
```

This does not render Helm charts or deploy anything. Test on a disposable cluster for that.

## Testing a branch

On a cluster installed from `clusters/test`, make Flux follow the branch:

```sh
flux suspend kustomization flux-system
kubectl -n flux-system patch gitrepository flux-system --type=merge \
  -p '{"spec":{"ref":{"branch":"<branch>"}}}'
flux reconcile source git flux-system
flux reconcile kustomization infra-controllers
```

Do not use `flux bootstrap` for this: it commits the branch name to the repository.

If the branch changes `clusters/test/infrastructure.yaml`, also apply that file with `kubectl apply -f`.

To return to `main`:

```sh
kubectl -n flux-system patch gitrepository flux-system --type=merge \
  -p '{"spec":{"ref":{"branch":"main"}}}'
flux reconcile source git flux-system
flux resume kustomization flux-system
```

## Upgrading dependencies

Pin exact versions, and update checksums or commit hashes along with them.

| Dependency | Where |
|---|---|
| [K3s](https://github.com/k3s-io/k3s/releases) | `ansible/site.yaml` |
| [cert-manager](https://github.com/cert-manager/cert-manager/releases) | `infrastructure/controllers/cert-manager/release.yaml` |
| [Flux](https://github.com/fluxcd/flux2/releases) | `clusters/*/flux-system/`: re-run the bootstrap with the new CLI, do not edit |
| CI tools and actions | `.github/workflows/ci.yaml` |
| Validation schemas | `scripts/validate.sh` |
