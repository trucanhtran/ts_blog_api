---
name: ts-review
description: Review the current branch's changes in ts_blog_api against the project's security, convention and clean-code rules in AGENTS.md before a pull request is opened or merged. Use when asked to review a diff, a branch or a PR in this repository.
---

# Review a ts_blog_api change

Review the change, not the whole codebase. Report problems; do not rewrite the code unless asked.

## 1. Collect the change

```bash
git fetch origin master
git diff --stat origin/master...HEAD
git diff origin/master...HEAD
git log --oneline origin/master..HEAD
```

If a PR number is given, use `gh pr diff <number>` and `gh pr view <number>` instead.
Read every changed file in full where the diff alone does not show enough context, and read
`AGENTS.md` sections 5–8.

## 2. Check, in this order

**Correctness**
- Does the code do what the Jira issue (`TS-<n>` in the branch name) asks? Edge cases: empty
  input, missing records, other users' records, drafts, pagination boundaries, concurrent likes.
- Migrations: reversible or clearly forward-only, additive, indexes and constraints match the
  validations, safe on a table that already has data.

**Security** (AGENTS.md §6). Any finding here is blocking.
- New actions: is `allow_unauthenticated_access` limited to reads? Do update/destroy check
  `*_by?(current_user)` and return 403? Do private records return 404 to others?
- Strong parameters: no `user_id`, `admin`, counters or ids that grant access accepted from params.
- Output goes through a serializer, and the serializer exposes no private field.
- SQL uses bound parameters; LIKE input goes through `sanitize_sql_like` / `Search.terms`.
- Uploads go through `Upload`; blobs are referenced by `Upload.id_for`, not `signed_id`.
- No secrets, tokens or personal data in code, fixtures, logs or error messages; new sensitive
  params are filtered in `filter_parameter_logging.rb`.
- Rate limits on endpoints that create accounts, send mail or store files.

**Conventions** (AGENTS.md §5)
- Responses use `json_response` / `serialize`; lists use `cursor_paginate` with the
  `{ data, meta }` envelope; errors use `{ error }` / `{ errors }`.
- Endpoint changes come with an rswag spec and a regenerated, committed `swagger/v1/swagger.yaml`,
  and the PR says the web app client must be regenerated.
- Business rules and permission checks in models, controllers thin, N+1 avoided (`includes`).
- Branch `ts-<n>-<slug>`, commit subjects and PR title start with `TS-<n>`.

**Clean code** (AGENTS.md §7)
- Names, method size, duplication with existing helpers, dead or commented-out code, debug
  output, TODOs without a Jira key, magic numbers.

**Tests**
- New behaviour and its failure paths (401, 403, 404, 422) are tested in
  `test/integration/api/v1/` or `test/models/`.

## 3. Run the checks

```bash
docker compose run --rm web bin/ci
```

If Docker is not available, say which checks you could not run instead of claiming they pass.

## 4. Report

Write the report in the user's language (Vietnamese for the owner), with code identifiers as is:

1. **Verdict**: ready to merge / needs changes / blocked.
2. **Blocking**: security problems, bugs, failing checks. Each with `file:line`, what is wrong,
   a concrete failure scenario and the fix.
3. **Should fix**: convention and clean-code problems, missing tests.
4. **Nits**: optional polish, kept short.
5. **Checks run**: each command and its result.

Do not report style issues RuboCop already enforces unless RuboCop is failing. If nothing is
wrong in a section, say so in one line.
