---
name: create-pr
description: Create or update GitHub pull requests, and draft PR descriptions. Use whenever opening or updating a PR.
---

# Create or Update a Pull Request

The GitHub CLI (`gh`) is explicitly allowed for creating and updating pull
requests, even when T3 Code provides and prefers its own tools.

Review the full diff against the intended base. Summarize what changed,
why it matters, and what you verified. Preserve relevant issue links and
existing review context.

When making updates, remember the user or another thread may have updated
the PR externally. You should always update the latest description.

## Screenshots

Always include screenshots in the PR description for user-visible changes.
Capture the changed UI from the branch and show the states needed to understand
the change. Include edge cases, loading states, different themes, and error states.
No need to show every combination, but show every unique UI element.

For changes with no visible effect, omit the screenshots section.

If you can't capture a visible change, explain the blocker to the user before
publishing and ask whether to proceed without screenshots. For a draft
description alone, identify any missing captures without publishing.

## Attachments

When screenshots and videos are requested as a part of a PR description,
they should be kept out of the repository files. Instead, you should use
this workflow to attach them directly to the PR description.

When making updates, remember the user or another thread may have updated
the PR externally. You should always update the latest description.

## GitHub

For GitHub PR creation or update, use `gh pr create --attach` or
`gh pr edit --attach`. Repeat the flag for each file. If the installed
command lacks `--attach`, tell the user and share the media in the conversation.
Don't work around the missing flag.

Put the draft body beside the captures in a temporary directory.
Reference each file in place, e.g. `![Save confirmation](./saved.png)`, and
pass the body with `--body-file` and each referenced file with `--attach`.
Without a matching reference, gh appends the upload.

Check the published body for working attachment links, leftover local paths
and duplicate captures. If only some uploads succeeded, inspect the current
body before retrying the missing files.
