---
name: aap-roadmap-changelog
description: Maintain the aap-demo open-work roadmap and unreleased changelog when prioritizing work or completing a tracked outcome. Use for roadmap reprioritization, adding planned work, or moving completed roadmap items into release notes.
---

# AAP roadmap and changelog maintenance

Use this skill to keep planning and delivery records truthful. It applies to
`docs/ROADMAP.md` and `docs/CHANGELOG.md`; it does not authorize implementation,
testing against live systems, committing, publishing, or deleting resources.

## Establish the change state

Read `AGENTS.md`, `README.md`, `CONTRIBUTING.md`, `docs/index.md`, the current
roadmap, and the current changelog before editing. Inspect the working tree so
unrelated user changes are preserved.

Classify the request before writing:

- **Open or reprioritized work:** add or move a roadmap row; do not describe it
  in the changelog as delivered.
- **Completed work:** remove its roadmap row and add an Unreleased changelog
  entry that describes the final behavior and validation evidence.
- **Documentation-only planning change:** the changelog may state that a design
  or planning document changed, but must say it does not implement the proposed
  capability.

Do not infer completion from a design, a parser entry, saved configuration, or a
mock. Completion needs the row's evidence requirement, focused validation, and
any explicitly required owner or live-environment approval.

## Maintain the roadmap

`docs/ROADMAP.md` contains open work only. Keep items ordered by dependency and
user impact: safety, authority, provenance, and truthful user feedback precede
new integrations, visual polish, and expansion work.

- Preserve a stable ID when reprioritizing an existing outcome. Give genuinely
  new work a descriptive, non-conflicting ID.
- Every row needs an outcome, an unblock condition, and observable completion
  evidence. Do not use roadmap rows as permission for live or external action.
- On completion, remove the row instead of marking it done or retaining it as
  history. Retain open dependent work and update its dependency if needed.
- When the roadmap executor blocks or fails an item, keep it open but move its
  unchanged row to the terminal **Deferred after executor blocks or failures**
  section so the next item can be assessed.
- Avoid duplicate rows. Merge overlapping open outcomes only when their owner,
  boundary, and proof requirements are the same; otherwise cross-reference them.

## Maintain the changelog

Put delivered changes under the existing Unreleased section. Describe what users
can now do, affected boundaries, and the tests or live evidence actually run.
Keep plans, wish lists, and unverified claims in the roadmap.

- State when work is simulated, local-only, read-only, untested live, or still
  blocked. Never turn configured or mocked behavior into an operational claim.
- Do not include secrets, credential values, private diagnostic output, or
  customer identifiers.
- Keep the entry scoped to the completed outcome; do not rewrite older entries
  merely to improve wording.

## Edit and verify

Use `apply_patch` for edits. Preserve document front matter and existing audit
entries. For every changed Markdown file, append exactly one current-UTC entry
to its terminal `## Edit history` section using the repository audit format;
add that section if absent. Do not create an audit-only change.

Lint the changed Markdown files with:

```bash
markdownlint <changed-files> --config .markdownlint.json
git diff --check
```

Run focused code tests only when implementation changed. Report changed roadmap
IDs, whether any rows were removed as completed, the changelog section updated,
validation performed, and any unverified boundary. Do not commit or publish
unless separately requested.

## Edit history

- `2026-12-17T17:31:59Z` — Requested by: user — Change: create a skill to automate roadmap and
  changelog updates — Synopsis: Created the repository skill for truthful open-work prioritization,
  completion removal, changelog recording, audit entries, and validation.
- `2026-12-17T20:57:15Z` — Requested by: user — Change: requeue blocked or failed roadmap items —
  Synopsis: Added the executor defer-and-continue maintenance rule.
