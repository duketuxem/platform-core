# Installation

This guide installs the platform on an x86_64 machine or VM. Before starting, fork the repository and
install the [required tools](README.md#requirements) on your workstation.

Replace these values in the commands:

| Value | Description |
|---|---|
| `<owner>` | Your GitHub account |
| `<host-ip>` | Host address |
| `<user>` | Your user on the host |
| `<env>` | Cluster to install: `home` for the main one, `test` for a disposable one |

## 1. Install Debian

[Verify the installer image](https://www.debian.org/CD/verify), then select only
**SSH server** and **standard system utilities**.

If you set a root password, `sudo` is not installed. Add it as root, then log in again:

```sh
apt install sudo
usermod -aG sudo <user>
```

## 2. Set up access and get the code

```sh
ssh-copy-id <user>@<host-ip>
git clone https://github.com/<owner>/platform-core.git
cd platform-core
```

## 3. Install K3s

Run from the repository. The comma after the address is required.

```sh
ansible-playbook -i '<host-ip>,' -u <user> --ask-become-pass ansible/site.yaml
```

## 4. Fetch the kubeconfig

```sh
mkdir -p ~/.kube
ansible all -i '<host-ip>,' -u <user> --become --ask-become-pass -m fetch \
  -a "src=/etc/rancher/k3s/k3s.yaml dest=$HOME/.kube/platform-<env> flat=true"
sed -i 's/127.0.0.1/<host-ip>/' ~/.kube/platform-<env>
chmod 600 ~/.kube/platform-<env>
export KUBECONFIG=~/.kube/platform-<env>
kubectl get nodes
```

The node should be `Ready`. The kubeconfig gives full access to the cluster, so keep it private.

`KUBECONFIG` is only set in the current shell. To keep it, add the `export` line to `~/.bashrc`. With
several clusters, set it by hand instead, to avoid running a command on the wrong one.

## 5. Bootstrap Flux

Create a [fine-grained token](https://github.com/settings/personal-access-tokens/new) with a short
expiry, limited to your fork, with these permissions:

| Permission | Used to |
|---|---|
| Contents: read and write | commit the Flux manifests |
| Administration: read and write | register the deploy key |

Run this command alone, then paste the token at the empty prompt and press Enter:

```sh
read -rs GITHUB_TOKEN && export GITHUB_TOKEN
```

Then install Flux:

```sh
flux bootstrap github --owner=<owner> --repository=platform-core \
  --personal --branch=main --path=clusters/<env>
```

Flux commits its own manifests to `clusters/<env>/flux-system/` on the `main` branch of your fork.

Once this succeeds, revoke the token and run `unset GITHUB_TOKEN`. Flux reads the repository with its
own deploy key.

## 6. Check the deployment

```sh
flux get kustomizations
flux get helmreleases -A
```

Everything should be ready within a few minutes.

To verify that the Flux images are genuine, list them:

```sh
kubectl -n flux-system get deployments \
  -o jsonpath='{range .items[*]}{.spec.template.spec.containers[0].image}{"\n"}{end}'
```

Then check the signature of each one:

```sh
cosign verify <image> \
  --certificate-identity-regexp='^https://github\.com/fluxcd/' \
  --certificate-oidc-issuer=https://token.actions.githubusercontent.com
```

## 7. Test the cluster

Issue a self-signed certificate to confirm that the cluster accepts resources and cert-manager works:

```sh
cat > /tmp/cert-test.yaml <<'YAML'
apiVersion: cert-manager.io/v1
kind: Issuer
metadata: {name: test, namespace: default}
spec: {selfSigned: {}}
---
apiVersion: cert-manager.io/v1
kind: Certificate
metadata: {name: test, namespace: default}
spec:
  secretName: test-tls
  dnsNames: [test.example.com]
  issuerRef: {name: test}
YAML
kubectl apply -f /tmp/cert-test.yaml
kubectl wait certificate/test --for=condition=Ready --timeout=60s
kubectl get issuer/test certificate/test secret/test-tls
```

All three should be listed, with the issuer and the certificate `READY`.

Then clean up. The Secret has to be deleted separately:

```sh
kubectl delete -f /tmp/cert-test.yaml
kubectl delete secret test-tls
```

## 8. Test the synchronisation

The revision shown by Flux should match the latest commit of your fork:

```sh
flux get sources git
git ls-remote origin main
```

Delete a resource managed by Flux:

```sh
kubectl delete ocirepository cert-manager -n cert-manager
kubectl get ocirepository -n cert-manager   # no resources found
```

Then confirm that Flux restores it:

```sh
flux reconcile kustomization infra-controllers --with-source
kubectl get ocirepository -n cert-manager
```
