#!/busybox/sh
# Sign the digests the publish step pushed (/workspace/digests) with infra's
# cosign key, in the old signature format (podman, bootc and rpm-ostree read
# only that one; a missing .sig fails here), with no transparency log (a public
# log would publish the image names). Then attest each server image's SBOM
# (/workspace/server-digests, sbom-<name>.json). Run in cosign's -dev image
# (busybox sh), as infra's images/cloudbuild.yaml sign step does.
set -eu
field() { printf '%s' "$CI_BUILD" | sed -nE "s/.*\"$1\" *: *\"([^\"]+)\".*/\1/p"; }
field cosign_private_key | sed 's/\\n/\n/g' >/tmp/cosign.key
COSIGN_PASSWORD=$(field cosign_password)
export COSIGN_PASSWORD
DOCKER_CONFIG=/tmp/cosign-docker
export DOCKER_CONFIG
mkdir -p "$DOCKER_CONFIG"
field ghcr_write_token | cosign login ghcr.io -u mbologna --password-stdin
while read -r ref; do
  cosign sign --yes --key /tmp/cosign.key --tlog-upload=false \
    --new-bundle-format=false --use-signing-config=false "$ref"
  cosign download signature "$ref" >/dev/null
done </workspace/digests
while read -r ref; do
  name=$(basename "${ref%@*}")
  cosign attest --yes --key /tmp/cosign.key --tlog-upload=false \
    --new-bundle-format=false --use-signing-config=false \
    --type spdxjson --predicate "/workspace/sbom-$name.json" "$ref"
done </workspace/server-digests
rm -f /tmp/cosign.key
