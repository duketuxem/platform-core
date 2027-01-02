# platform-core

A self-hosted Kubernetes platform for a single machine, defined in Git.

It turns a Debian host into a [K3s](https://k3s.io) cluster kept in sync with this repository by
[Flux](https://fluxcd.io). Fork it, install it, and the files in your fork define what the cluster runs.

> [!NOTE]
> This project is at an early stage. It provides the base described below, not a complete platform yet.

## Features

| Feature | Provided by | Status |
|---|---|---|
| Kubernetes, ingress, local storage | K3s | Available |
| Deployment from Git | Flux | Available |
| TLS certificates | [cert-manager](https://cert-manager.io) | Installed, needs an issuer |
| Redundant storage and backups | | Planned |
| Monitoring and logs | | Planned |
| Intrusion detection | | Planned |

## Requirements

- **Host:** an x86_64 machine or VM
- **Linux workstation:** `git`, Ansible, `kubectl`, Flux CLI 2.10 and
  [cosign](https://docs.sigstore.dev/cosign/system_config/installation/)
- **GitHub:** an account to host your fork

## Installation

Fork this repository, then follow [INSTALL.md](INSTALL.md).

## Usage

Edit the manifests and push to the `main` branch of your fork. Flux checks it every minute and applies
what changed.

To add a component, create its directory in `infrastructure/controllers/` and list it in the
`kustomization.yaml` there.

To see what is deployed:

```sh
flux get kustomizations
flux get helmreleases -A
```

Two things to know:

- **Flux only manages what is in Git.** It reverts manual changes to those resources, but neither
  reports nor removes resources created by hand, so a cluster can still drift.
- **Forks of a public repository are public.** Do not commit secrets, addresses or domain names.

## Repository structure

```
ansible/            K3s installation on the host
clusters/
  home/             entry point for the main cluster
  test/             entry point for a disposable cluster
infrastructure/     components deployed on every cluster
scripts/            manifest validation
```

Two other repositories complete the platform:

- [platform-services](https://github.com/duketuxem/platform-services): the applications running on it.
  Empty for now.
- `platform-secrets`: your own private repository, kept offline, for addresses, domains and encrypted
  secrets.

## Design

- **K3s on Debian:** light enough for one machine, on a system that is easy to debug and recover.
- **Ansible for the host, Flux for the cluster:** Ansible only installs K3s. Flux deploys the rest.
- **Shared components:** clusters use the same `infrastructure/`, so a change can be tried on one before
  it reaches the other.
- **Plain manifests first:** Helm is only used for projects distributed as a chart.
- **Pinned versions:** nothing upgrades by itself. K3s downloads are also verified by checksum. The
  cert-manager and Flux images are pinned by tag only.

## Contributing

See [CONTRIBUTING.md](CONTRIBUTING.md).

## License

[MIT](LICENSE)
