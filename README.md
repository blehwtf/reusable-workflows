# blehwtf/reusable-workflows

Reusable GitHub Actions workflows and composite actions for `blehwtf` repositories.

## Reusable components

### Semantic versioning

Computes the next SemVer version from Conventional Commits, tags it, bumps a
version file, and creates a GitHub Release — no external service required.

- Composite action: [`.github/actions/semantic-version`](.github/actions/semantic-version)
- Reusable workflow: [`.github/workflows/semantic-version.yml`](.github/workflows/semantic-version.yml)

Call it from another repo as a reusable workflow (recommended — handles
checkout, permissions and the release token for you):

```yaml
name: Release

on:
  push:
    branches: [main]

permissions: {}

jobs:
  release:
    # Pin to a full commit SHA of this repository.
    uses: blehwtf/reusable-workflows/.github/workflows/semantic-version.yml@<commit-sha>
    permissions:
      contents: read
    with:
      app-client-id: ${{ vars.SEMVER_APP_CLIENT_ID }}
      version-file: package.json # optional; omit to auto-detect, "none" to disable
    secrets:
      app-private-key: ${{ secrets.SEMVER_APP_PRIVATE_KEY }}
```

The workflow pushes tags and creates releases with a short-lived token from a
GitHub App, not a PAT. The token is limited to the calling repository and to
`contents: write`, and expires after an hour. The caller's `GITHUB_TOKEN` only
needs `contents: read`.

If `commit-version-file` is on and the default branch is protected, the App
must be allowed to bypass that protection to push the version-bump commit.
Tag-only releases (`version-file: none`) need no bypass.

#### One-time org setup

1. **Create the App:** Organization settings → Developer settings → GitHub Apps
   → New GitHub App.
   - Name: e.g. `blehwtf-semver`. Homepage URL: this repository.
   - Webhook: turn **Active** off.
   - Repository permissions: **Contents: Read and write** (Metadata: Read-only
     is added automatically). Nothing else.
   - Where can this App be installed: **Only on this account**.
2. **Generate a private key** on the App's settings page (a `.pem` file
   downloads) and note the App's **Client ID**.
3. **Install the App** on the organization, for all repositories or only the
   ones that release.
4. **Store the credentials** in Organization settings → Secrets and variables →
   Actions:
   - Variable `SEMVER_APP_CLIENT_ID` = the Client ID.
   - Secret `SEMVER_APP_PRIVATE_KEY` = the full contents of the `.pem` file.

   Give both the same repository access as the App installation. Then delete
   the downloaded `.pem` file.

This repository is public, so any repository can call its workflows without
extra Actions access settings. Keep it free of secrets.

Or use the composite action directly as a step in your own job:

```yaml
permissions:
  contents: write

steps:
  - uses: actions/checkout@3d3c42e5aac5ba805825da76410c181273ba90b1  # v7.0.1
    with:
      fetch-depth: 0

  - id: semver
    uses: blehwtf/reusable-workflows/.github/actions/semantic-version@<commit-sha>
```

See the [action README](.github/actions/semantic-version/README.md) for the
full list of inputs/outputs and how the version bump is decided.

Pin callers to a full commit SHA rather than a branch or tag: a branch moves
with every merge, and a tag can be moved.
