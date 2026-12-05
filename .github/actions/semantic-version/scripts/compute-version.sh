#!/usr/bin/env bash
# Computes the next semantic version from Conventional Commits since the last
# matching tag, and writes the result to $GITHUB_OUTPUT.
set -eo pipefail

TAG_PREFIX="${TAG_PREFIX:-v}"
INITIAL_VERSION="${INITIAL_VERSION:-0.1.0}"

semver_bump() {
  local version="$1" level="$2"
  IFS='.' read -r major minor patch <<<"$version"
  case "$level" in
    major) echo "$((major + 1)).0.0" ;;
    minor) echo "${major}.$((minor + 1)).0" ;;
    patch) echo "${major}.${minor}.$((patch + 1))" ;;
    *) echo "$version" ;;
  esac
}

last_tag=$(git tag --list "${TAG_PREFIX}*" --sort=-v:refname | head -n1 || true)

if [[ -z "$last_tag" ]]; then
  current_version="0.0.0"
  range="HEAD"
  has_prior_tag=false
else
  current_version="${last_tag#"$TAG_PREFIX"}"
  range="${last_tag}..HEAD"
  has_prior_tag=true
fi

bump="none"
breaking_entries=()
feat_entries=()
fix_entries=()
other_entries=()

while IFS=$'\x1f' read -r -d $'\x1e' hash subject body; do
  hash="${hash//$'\n'/}"
  [[ -z "$hash" ]] && continue
  short="${hash:0:7}"

  type="" scope="" bang="" desc="$subject"
  if [[ "$subject" =~ ^([a-zA-Z]+)(\(([^\)]*)\))?(!)?:\ (.*)$ ]]; then
    type="${BASH_REMATCH[1]}"
    scope="${BASH_REMATCH[3]}"
    bang="${BASH_REMATCH[4]}"
    desc="${BASH_REMATCH[5]}"
  fi

  is_breaking=false
  if [[ "$bang" == "!" || "$body" == *"BREAKING CHANGE"* || "$body" == *"BREAKING-CHANGE"* ]]; then
    is_breaking=true
  fi

  entry="- ${desc} (${short})"
  [[ -n "$scope" ]] && entry="- **${scope}:** ${desc} (${short})"

  if $is_breaking; then
    breaking_entries+=("$entry")
    bump="major"
  elif [[ "$type" == "feat" ]]; then
    feat_entries+=("$entry")
    [[ "$bump" != "major" ]] && bump="minor"
  elif [[ "$type" == "fix" || "$type" == "perf" ]]; then
    fix_entries+=("$entry")
    [[ "$bump" == "none" ]] && bump="patch"
  elif [[ -n "$type" ]]; then
    other_entries+=("$entry")
  fi
done < <(git log --no-merges --pretty=format:'%H%x1f%s%x1f%b%x1e' "$range" 2>/dev/null || true)

commit_count=$(git rev-list --count "$range" 2>/dev/null || echo 0)

if [[ "$has_prior_tag" == false ]]; then
  if [[ "$commit_count" -gt 0 ]]; then
    bump="initial"
    next_version="$INITIAL_VERSION"
    released=true
  else
    next_version="$current_version"
    released=false
  fi
elif [[ "$bump" == "none" ]]; then
  next_version="$current_version"
  released=false
else
  next_version=$(semver_bump "$current_version" "$bump")
  released=true
fi

tag="${TAG_PREFIX}${next_version}"

append_section() {
  local title="$1"
  shift
  local entries=("$@")
  if [[ ${#entries[@]} -gt 0 ]]; then
    changelog+="### ${title}"$'\n'
    for e in "${entries[@]}"; do
      changelog+="${e}"$'\n'
    done
    changelog+=$'\n'
  fi
}

changelog=""
append_section "⚠ BREAKING CHANGES" "${breaking_entries[@]}"
append_section "Features" "${feat_entries[@]}"
append_section "Bug Fixes" "${fix_entries[@]}"
append_section "Other Changes" "${other_entries[@]}"
[[ -z "$changelog" ]] && changelog="No relevant changes."

{
  echo "current-version=${current_version}"
  echo "next-version=${next_version}"
  echo "bump=${bump}"
  echo "released=${released}"
  echo "tag=${tag}"
  echo "changelog<<CHANGELOG_EOF"
  echo "${changelog}"
  echo "CHANGELOG_EOF"
} >>"$GITHUB_OUTPUT"

echo "current-version: ${current_version}"
echo "next-version:    ${next_version}"
echo "bump:            ${bump}"
echo "released:        ${released}"
echo "tag:             ${tag}"
