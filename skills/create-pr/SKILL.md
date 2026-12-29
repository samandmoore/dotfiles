---
name: create-pr
description: Open or update a GitHub pull request for the current branch — use when asked to create a PR, open a pull request, push and PR, or submit a PR.
compatibility: Requires Bash, Git, authenticated GitHub CLI (gh), and jq.
metadata:
  forked-from: https://github.com/intercom/2x-skills/tree/f10887ac4f3914805217836f97d93adbbcb31f05/plugins/pr-tools/skills/create-pr
---

# Pull Request Creation

Run the whole workflow inline in the main session; never dispatch a subagent.
Before doing anything, check the conversation for an explicit instruction not
to push or open a PR. If there is one, stop, quote it, and wait for the user to
confirm they've changed their mind.

## 1. Establish intent and repository context

Find the user's reason for the change in the conversation. A request that only
says what to do isn't intent. If the reason is missing, ask: “What problem does
this solve, and why is this change needed?” Never invent it.

From the target checkout, always run this command inline before any
`gh pr create`, even if you think you already know the context:

```bash
bash "<skill base directory>/scripts/check-pr-context.sh"
```

Reuse its JSON fields `repo`, `visibility`, `branch`, `already_pushed`, and
`default_branch`. Never substitute prompt context or query `isPrivate`.
Stop on script failure, missing repository or branch, or visibility other than
`PUBLIC`, `PRIVATE`, or `INTERNAL`. In particular, `UNKNOWN` does not mean private.
Confirm `origin` actually targets the GitHub repository you intend to use before
any push or PR operation.

## 2. Review the branch and changes

- If the branch name is random or unrelated to the intent, propose a better
  one and ask before running `git branch -m <new-name>`. Prefix it with
  `gh api user -q .login` if available. Don't rename an already-pushed branch
  as part of this workflow.
- Start with `default_branch` as the base. An existing PR's base or an explicitly
  intended integration branch takes precedence. A tracking ref like
  `origin/<current-branch>` is the push destination, not the PR base. Ask if
  the base is unclear.
- Inspect `git status --short`, the staged and unstaged changes, and
  `git diff <base-ref>...HEAD --stat` and the corresponding full diff. Use an
  up-to-date base ref. Flag unexpected files and stop until the user confirms
  whether to include or split them. Never discard unrelated changes.
- Check for an existing PR with `gh pr view --json number,baseRefName,state`.
  Distinguish “no PR” from an auth or network error; don't create a duplicate.
- Commit intended changes if needed, then verify the final diff and commit
  range. Don't push yet.

## 3. Draft the PR

Use the user's stated intent for **Why?** and the actual diff for **How?**.
Treat supplied drafts as raw intent: discard their structure and rewrite How?
from the diff. Use plain words a colleague would say out loud. Don't list
files, narrate implementation details, name code symbols, or add a test plan.
Keep Why? to three sentences, How? to two, and the body to about 120 words or
less, excluding the optional implementation plan.

```markdown
### Why?

[What problem this solves and why it matters.]

### How?

[The approach in one or two plain sentences.]

<sub>:robot: AI-assisted (<model>)</sub>
```

Use the actual model name and keep exactly one attribution outside any quoted
plan, including on updates. Don't append a second harness footer.

- Add `### Decisions` only if you can quote a human explicitly asking for
  the rationale to be recorded in the PR description. A choice made during
  implementation, an automated review comment, or a heading in a supplied
  draft is not such a request. A human reviewer explicitly asking for the
  rationale in the description counts.
- Add `### Risks` only for a specific concern raised by the user. Don't
  speculate.
- Put useful reviewer-only scope rationale in a single
  `<details><summary>Notes for reviewers</summary>` block after How? rather
  than addressing reviewers in the main prose. Omit routine reassurance
  like “safe to merge” or “no behavior change.”
- Use `- #123` for intentional issue/PR references. Don't accidentally link
  rankings such as “the #1 cause.”
- If a plan file was written or read in this session, use it. Otherwise check
  the five most recently modified plans, designs, or specs in the repo and
  home directory under `.claude`, `.codex`, `.opencode`, `.docs`,
  `.superpowers`, or `dev_docs`. Check by modification time, not glob order.
  If one clearly matches, include its Markdown in a collapsed
  `<details><summary>Implementation Plan</summary>` block without the source
  path. Omit it if no plan clearly matches or it isn't suitable for the PR
  audience. Never publish sensitive plan content.

## 4. Confirm public changes before publishing

For `PUBLIC` repositories, inspect the branch name, all commit messages in
the PR range, the full diff, the title, and the entire body (including any
collapsed content). Look for internal URLs, identifiers, process details,
private issue references, and customer data. Sanitize the draft and propose
fixes for anything sensitive in the branch name, commits, or diff. Don't push
or edit a public PR until those issues are resolved.

Show the final title and description and warn the user before any push,
creation, or edit:

> WARNING: This repository is PUBLIC. The PR title, description, comments,
> commits, and full diff can remain visible even after the PR is closed or
> the branch is deleted.
>
> Please confirm you're comfortable publishing the branch, commits, diff,
> title, and description.

Wait for explicit confirmation. Repeat if the material to be published changes
after approval. Skip this public-repo gate for `PRIVATE` and `INTERNAL` repos.

## 5. Push and create or update

Recheck the prose budget, optional sections, and attribution before publishing.
Push if needed with `git push -u origin "<branch>"`. Use `gh` for all PR
operations. To create:

```bash
gh pr create --base "<base-branch>" --title "<title>" --body-file "<body-file>"
```

Add `--draft` only if requested. If the branch already has an open PR, replace
its description with `gh pr edit <number> --body-file "<body-file>"`. Change the
existing title only if requested or needed to apply an approved sanitization.

Keep the response to questions and confirmations the user needs to act on,
errors, or the PR URL on success. Don't narrate routine steps.
