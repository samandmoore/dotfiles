#!/usr/bin/env bash
# Run from the target checkout. Prints PR context as JSON without modifying Git.

set -o pipefail

REPO_FULL=$(git config --get remote.origin.url 2>/dev/null | sed -E 's|^.*github\.com[:/]||; s|\.git$||') || REPO_FULL=""

GH_REPO=()
if [[ "$REPO_FULL" =~ ^[A-Za-z0-9._-]+/[A-Za-z0-9._-]+$ ]]; then
  GH_REPO=("$REPO_FULL")
fi

VISIBILITY=$(gh repo view "${GH_REPO[@]}" --json visibility -q '.visibility' 2>/dev/null) || VISIBILITY=""
: "${VISIBILITY:=UNKNOWN}"

BRANCH=$(git branch --show-current 2>/dev/null) || BRANCH=""

ALREADY_PUSHED=false
if [[ -n "$BRANCH" ]]; then
  REMOTE_HEAD=$(git ls-remote --heads origin "refs/heads/$BRANCH") || exit 1
  if [[ -n "$REMOTE_HEAD" ]]; then
    ALREADY_PUSHED=true
  fi
fi

DEFAULT_BRANCH=$(gh repo view "${GH_REPO[@]}" --json defaultBranchRef -q '.defaultBranchRef.name' 2>/dev/null)
if [[ -z "$DEFAULT_BRANCH" || "$DEFAULT_BRANCH" == "null" ]]; then
  DEFAULT_BRANCH=$(git symbolic-ref --quiet --short refs/remotes/origin/HEAD 2>/dev/null | sed 's|^origin/||')
fi
: "${DEFAULT_BRANCH:=main}"

jq -nc \
  --arg repo "$REPO_FULL" \
  --arg visibility "$VISIBILITY" \
  --arg branch "$BRANCH" \
  --argjson already_pushed "$ALREADY_PUSHED" \
  --arg default_branch "$DEFAULT_BRANCH" \
  '{repo:$repo,visibility:$visibility,branch:$branch,already_pushed:$already_pushed,default_branch:$default_branch}'
