# Agent guidelines

Read [CONTRIBUTING.md](CONTRIBUTING.md) first. In addition:

- This repository is public. Never commit secrets, real domains, IP addresses, host names or detection rules.
- Never push to `main`. Open a pull request.
- Never request or use credentials for a live cluster.
- Pin every version, never `latest`. Verify downloads against a pinned checksum and pin GitHub Actions to a commit.
- Do not edit `clusters/*/flux-system/`. Flux generates it.
- Run `scripts/validate.sh` before opening a pull request.
