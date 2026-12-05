#!/usr/bin/env bash
# Bumps the version field in a version file in place.
# Usage: bump-version-file.sh <file> <new-version> <format: json|toml|plain>
set -eo pipefail

file="$1"
new_version="$2"
format="$3"

case "$format" in
  json)
    tmp="$(mktemp)"
    jq --arg v "$new_version" '.version = $v' "$file" >"$tmp"
    mv "$tmp" "$file"
    ;;
  toml)
    # Replaces only the first `version = "..."` line (the [package]/[project]
    # table at the top of Cargo.toml/pyproject.toml), leaving dependency
    # version fields further down untouched.
    NEW_VERSION="$new_version" perl -0pi -e 's/^(version\s*=\s*")[^"]*(")/$1 . $ENV{NEW_VERSION} . $2/me' "$file"
    ;;
  plain)
    printf '%s\n' "$new_version" >"$file"
    ;;
  *)
    echo "Unknown version file format: $format" >&2
    exit 1
    ;;
esac
