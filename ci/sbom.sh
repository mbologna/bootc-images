#!/busybox/sh
# An SBOM (SPDX) for each published server image (/workspace/server-digests),
# attested by sign.sh. Run in syft's -debug image (busybox sh; syft is /syft),
# as infra's images/cloudbuild.yaml sbom-servers step does.
set -eu
SYFT_REGISTRY_AUTH_AUTHORITY=ghcr.io
SYFT_REGISTRY_AUTH_USERNAME=mbologna
SYFT_REGISTRY_AUTH_PASSWORD=$(printf '%s' "$CI_BUILD" | sed -nE 's/.*"ghcr_write_token" *: *"([^"]+)".*/\1/p')
export SYFT_REGISTRY_AUTH_AUTHORITY SYFT_REGISTRY_AUTH_USERNAME SYFT_REGISTRY_AUTH_PASSWORD
while read -r ref; do
  name=$(basename "${ref%@*}")
  /syft scan "registry:$ref" -o "spdx-json=/workspace/sbom-$name.json"
done </workspace/server-digests
