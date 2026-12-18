---
name: pr-media
description: Capture, attach or update screenshots and videos for GitHub pull request descriptions
---

# PR screenshots and videos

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
