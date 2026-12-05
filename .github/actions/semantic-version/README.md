# semantic-version

Composite action that computes the next [SemVer](https://semver.org) version
from [Conventional Commits](https://www.conventionalcommits.org) since the
last matching tag, then (optionally) bumps a version file, tags, pushes, and
creates a GitHub Release.

No external service or npm dependency — commit parsing is a self-contained
shell script.

## How the bump is decided

Commits since the last tag matching `tag-prefix*` are scanned:

| Commit                                         | Bump      |
| ----------------------------------------------- | --------- |
| `feat!:` / `fix!:` / any type with `!`, or a `BREAKING CHANGE:` footer | major |
| `feat: ...`                                     | minor     |
| `fix: ...` / `perf: ...`                        | patch     |
| anything else (`docs:`, `chore:`, `ci:`, ...)   | no bump on its own |

If no tag exists yet, the first release is `initial-version` (default
`0.1.0`) as long as there is at least one commit. If nothing since the last
tag qualifies for a bump, `released` is `false` and no tag/commit/release is
created.

## Usage

```yaml
permissions:
  contents: write

steps:
  - uses: actions/checkout@3d3c42e5aac5ba805825da76410c181273ba90b1  # v7.0.1
    with:
      fetch-depth: 0 # required: needs full history to find the last tag

  - id: semver
    uses: blehwtf/reusable-workflows/.github/actions/semantic-version@<commit-sha>
    with:
      tag-prefix: v
      version-file: package.json # or omit to auto-detect

  - run: echo "released ${{ steps.semver.outputs.tag }}"
    if: steps.semver.outputs.released == 'true'
```

Most consumers should prefer the wrapping reusable workflow instead
([`../../workflows/semantic-version.yml`](../../workflows/semantic-version.yml)),
which handles checkout and permissions for you — see the repo root
[README](../../../README.md) for that usage.

## Inputs

| Input                  | Default                            | Description |
| ----------------------- | ----------------------------------- | ----------- |
| `tag-prefix`            | `v`                                  | Prefix for version tags. |
| `initial-version`       | `0.1.0`                              | Version used when no prior tag exists. |
| `version-file`          | *(auto-detect)*                      | `package.json`, `Cargo.toml`, `pyproject.toml`, a plain `VERSION` file, or `none` to disable. |
| `commit-version-file`   | `true`                               | Commit the bumped version file. |
| `commit-message`        | `chore(release): ${tag} [skip ci]`   | Template for the version-bump commit; `${tag}` is substituted. |
| `create-tag`            | `true`                               | Create the git tag. |
| `push`                  | `true`                               | Push the tag/commit to `origin`. |
| `create-release`        | `true`                               | Create a GitHub Release for the tag. |
| `dry-run`               | `false`                              | Compute only; no writes/tags/pushes/releases. |
| `github-token`          | `${{ github.token }}`                | Token for push and release creation. |

## Outputs

| Output           | Description |
| ----------------- | ----------- |
| `current-version` | Version of the most recent matching tag (`0.0.0` if none). |
| `next-version`    | Computed next version, without the tag prefix. |
| `tag`             | Full next tag, e.g. `v1.2.3`. |
| `bump`            | `major`, `minor`, `patch`, `initial`, or `none`. |
| `released`        | `"true"` if a new version was computed. |
| `changelog`       | Generated Markdown changelog for commits since the last tag. |

## Limitations

- Version comparison assumes plain `MAJOR.MINOR.PATCH` tags (no pre-release
  or build-metadata handling).
- The `toml` version-file format updates only the *first* `version = "..."`
  line in the file — the convention for the `[package]`/`[project]` table at
  the top of `Cargo.toml`/`pyproject.toml` — so dependency version pins
  further down are left untouched.
