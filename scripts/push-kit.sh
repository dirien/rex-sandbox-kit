#!/usr/bin/env bash
# push-kit.sh: publish the kit-spec v3 mixin in kit/ as a multi-arch OCI image.
#
#   ./scripts/push-kit.sh                     # ghcr.io/dirien/rex-kit:latest
#   TAG=v0.1.0 ./scripts/push-kit.sh          # a specific tag
#   REGISTRY=ghcr.io/you ./scripts/push-kit.sh
#
# The docker/sandbox-kit:3 BuildKit frontend builds and validates the kit. Use a
# docker-container builder (BUILDER=<name>, or docker/setup-buildx-action in
# CI): the classic docker driver can drop the descriptor annotations.
set -euo pipefail

registry="${REGISTRY:-ghcr.io/dirien}"
name="${KIT_NAME:-rex-kit}"
tag="${TAG:-latest}"
platforms="${PLATFORMS:-linux/amd64,linux/arm64}"
repo_root="$(cd "$(dirname "$0")/.." && pwd)"
image="${registry}/${name}"

docker buildx build ${BUILDER:+--builder "$BUILDER"} "$repo_root/kit" \
  -f "$repo_root/kit/rex.yaml" \
  --platform "$platforms" \
  --provenance=mode=min \
  --push -t "${image}:${tag}"
echo "pushed ${image}:${tag}"
