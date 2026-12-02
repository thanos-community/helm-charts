#!/usr/bin/env bash
#
# Print the kindest/node images built for a kind release as a JSON matrix:
#   [{"k8s":"v1.34.11","image":"kindest/node:v1.34.11@sha256:..."}, ...]
#
# The list comes from the release notes of that kind version, which name every
# node image the release was built and tested with. Pinning KIND_VERSION in the
# CI workflow (bumped by Renovate) is what makes the install matrix grow: a new
# kind release brings the new Kubernetes minors along.
#
# Usage: KIND_VERSION=v0.33.0 .github/kind-node-images.sh
# Requires: gh (authenticated via GH_TOKEN in CI), jq.

set -o errexit
set -o nounset
set -o pipefail

: "${KIND_VERSION:?KIND_VERSION must be set, e.g. v0.33.0}"

notes="$(gh release view "${KIND_VERSION}" --repo kubernetes-sigs/kind --json body --jq .body)"

# Release notes list images as "* v1.37.0: `kindest/node:v1.37.0@sha256:...`"
# (older releases use "-" bullets). The backticks are literal, not expansions.
# shellcheck disable=SC2016
images="$(printf '%s\n' "${notes}" \
  | grep -oE '^[[:space:]]*[-*][[:space:]]+v1\.[0-9]+\.[0-9]+:[[:space:]]+`kindest/node:v1\.[0-9]+\.[0-9]+@sha256:[0-9a-f]{64}`' \
  | grep -oE 'kindest/node:v1\.[0-9]+\.[0-9]+@sha256:[0-9a-f]{64}' \
  | sort -u -V || true)"

if [ -z "${images}" ]; then
  echo "no kindest/node images found in the kind ${KIND_VERSION} release notes" >&2
  exit 1
fi

printf '%s\n' "${images}" | jq -R -s -c '
  split("\n") | map(select(length > 0))
  | map({k8s: (capture("node:(?<v>v[0-9.]+)@").v), image: .})'
