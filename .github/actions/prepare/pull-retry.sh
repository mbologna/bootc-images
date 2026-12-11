#!/usr/bin/env bash
# pull-retry.sh <image>: docker pull, retried with a growing wait, for the
# registries' passing 5xx errors (Docker Hub, run 48867490142).
set -euo pipefail
for try in 1 2 3 4 5; do
  docker pull -q "$1" >/dev/null && exit 0
  ((try < 5)) || { echo "could not pull $1" >&2; exit 1; }
  echo "pull of $1 failed, retrying in $((try * 20)) s"
  sleep $((try * 20))
done
