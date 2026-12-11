# bootc-images

The GitHub Actions build of the bootc images defined in
[mbologna/infra](https://codeberg.org/mbologna/infra) (`images/`):

- the desktops `ghcr.io/mbologna/desktop-silverblue` and `desktop-kinoite`
  (Fedora Silverblue and Kinoite);
- the servers `ghcr.io/mbologna/server-oscar`, `server-yankee` and
  `server-papa` (Fedora bootc plus each host's capabilities, rendered from
  infra's Ansible roles).

This repository holds only the workflow. The image definitions, the build
scripts (`scripts/image-*.sh`) and their tool pins live in infra. Each job
clones infra at the commit it is given and runs those scripts, the same ones
infra's Cloud Build job (`images/cloudbuild.yaml`) runs.

## A run

Actions, **images**, *Run workflow*. It takes an infra commit (empty: `main`),
and `security` to promote the server images straight to `:stable` and
`:monthly`. Five jobs run side by side, one per image, each on its own runner:

| Step | What happens |
|---|---|
| Prepare | Masks the secrets, frees about 30 GB of the runner's toolchains, puts `/workspace` on the biggest disk, clones infra, copies regctl out of its pinned image |
| Render (servers) | The host's inputs from infra's roles, SOPS off, with no secret variable defined |
| Build | `podman build` in a privileged podman container (the kernel's overlay); a server image whose content is already published is dropped here |
| Rechunk | chunkah: content-based layers, so an update downloads only what changed |
| Boot test (servers) | The image installs itself to a raw disk (`bootc install to-disk`) and QEMU boots it under KVM; the verdict comes from greenboot's checks and `bootc status` |
| Publish | Pushed once to GHCR and tagged `:candidate` by digest; a server only after its boot test passed |
| SBOM, Sign | An SPDX SBOM per server image; cosign signatures (old format, no transparency log) and the SBOM attestation, with infra's key |
| Promote (servers) | The content tag, then `scripts/image-promote.sh` for oscar's and yankee's channels; papa stays at `:candidate` |

## Secrets

One repository secret, `CI_BUILD`: the same JSON as infra's
`ci/secrets/ci-build.enc.yaml` (SOPS). It holds the Codeberg token for the
clone, the GHCR write token, the cosign key and password, yankee's MOK key and
certificate, and restic-backup's read-only deploy token. The Prepare step
masks every value in it. Pull requests from forks never see it, and only the
owner can start a run. Update it from infra's checkout:

```sh
sops -d --output-type json ci/secrets/ci-build.enc.yaml | jq -c 'del(.sops)' |
  gh secret set CI_BUILD -R mbologna/bootc-images
```

## Public logs

This repository is public, so its Actions logs are too: package lists, file
names and host names show in them, by design. Secrets never do.
