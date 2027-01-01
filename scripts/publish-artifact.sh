#!/usr/bin/env bash
# Publishes the plan as a pull request artifact: a document of its own in the
# Artifacts tab of the pull request, tied to the commit it was built from, and
# replaced by the next run rather than piling up one per push.
# Usage: publish-artifact.sh OWNER/REPO PR PLAN_FILE [COMMIT_OID]
# Needs GH_TOKEN with pull-requests write. Pull request artifacts are a public
# preview of GitHub.com; where they are not open the call is refused, and this
# script exits non-zero, as it does on any other failure.
set -euo pipefail

repo=$1 pr=$2 plan=$3 commit=${4:-}
# The name addresses the document: publishing it again writes a new version of
# the same one. It is also what the Artifacts tab shows.
name=cribelo-plan
body="${RUNNER_TEMP:-/tmp}/cribelo-artifact.json"

# A generic artifact is a Markdown document. The plan links to the diff and
# embeds nothing, so it carries no attachment, which would need a token allowed
# to read /user. An empty commit saves the document without tying it to one.
jq -Rs --arg commit "$commit" \
  '{type: "generic", body: .} | if $commit == "" then . else .commit_oid = $commit end' \
  "$plan" > "$body"

# 201 created, 200 replaced; the endpoint is the one the gh pr-artifact
# extension calls, https://github.com/github/gh-pr-artifact.
gh api -X PUT "repos/$repo/pulls/$pr/artifacts/$name" --input "$body" > /dev/null
