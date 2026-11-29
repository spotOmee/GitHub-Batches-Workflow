#!/usr/bin/env bash
# Autonomous GitHub Profile Badge Claimer
# Triggers self-claimable GitHub Achievements (Quickdraw, Pull Shark, YOLO,
# and optional Pair Extraordinaire) on a target repository using the `gh` CLI.

set -euo pipefail

REPO=""
PULL_SHARK_COUNT=2
DO_QUICKDRAW=true
DO_PULL_SHARK=true
DO_YOLO=true
USE_BRANCH_PROTECTION=true
COAUTHOR=""
DRY_RUN=false
WORK_DIR=""
PROTECTION_APPLIED=false
DEFAULT_BRANCH=""

usage() {
  cat <<'EOF'
Usage: claim_badges.sh [OPTIONS]

Options:
  --repo OWNER/REPO          Target repository (defaults to current git remote)
  --pull-shark-count N       Number of PRs to create & merge (default: 2; 16 for Bronze)
  --coauthor "Name <email>"  Optional Co-authored-by trailer for Pair Extraordinaire
  --skip-quickdraw           Skip Quickdraw (open & close issue within 5 min)
  --skip-pull-shark          Skip Pull Shark PR batch
  --skip-yolo                Skip YOLO (unreviewed PR merge with branch protection bypass)
  --no-branch-protection     Do not toggle temporary branch protection for YOLO
  --dry-run                  Print planned actions without making GitHub changes
  -h, --help                 Show this help message
EOF
}

log() {
  printf '[badge-claimer] %s\n' "$*"
}

die() {
  printf '[badge-claimer] ERROR: %s\n' "$*" >&2
  exit 1
}

cleanup() {
  if [[ "$PROTECTION_APPLIED" == "true" && -n "$REPO" && -n "$DEFAULT_BRANCH" ]]; then
    log "Removing temporary branch protection on $REPO:$DEFAULT_BRANCH..."
    gh api -X DELETE "repos/$REPO/branches/$DEFAULT_BRANCH/protection" >/dev/null 2>&1 || true
  fi
  if [[ -n "$WORK_DIR" && -d "$WORK_DIR" ]]; then
    rm -rf "$WORK_DIR"
  fi
}
trap cleanup EXIT

while [[ $# -gt 0 ]]; do
  case "$1" in
    --repo)
      REPO="${2:-}"
      shift 2
      ;;
    --pull-shark-count)
      PULL_SHARK_COUNT="${2:-2}"
      shift 2
      ;;
    --coauthor)
      COAUTHOR="${2:-}"
      shift 2
      ;;
    --skip-quickdraw)
      DO_QUICKDRAW=false
      shift
      ;;
    --skip-pull-shark)
      DO_PULL_SHARK=false
      shift
      ;;
    --skip-yolo)
      DO_YOLO=false
      shift
      ;;
    --no-branch-protection)
      USE_BRANCH_PROTECTION=false
      shift
      ;;
    --dry-run)
      DRY_RUN=true
      shift
      ;;
    -h|--help)
      usage
      exit 0
      ;;
    *)
      die "Unknown option: $1"
      ;;
  esac
done

command -v gh >/dev/null 2>&1 || die "GitHub CLI (gh) is required."
command -v git >/dev/null 2>&1 || die "git is required."
gh auth status >/dev/null 2>&1 || die "Not authenticated with gh. Run 'gh auth login' or set GH_TOKEN."

if [[ -z "$REPO" ]]; then
  REPO="$(gh repo view --json nameWithOwner --jq .nameWithOwner 2>/dev/null || true)"
fi
[[ -n "$REPO" ]] || die "Could not determine target repository. Pass --repo OWNER/REPO."

if ! [[ "$PULL_SHARK_COUNT" =~ ^[0-9]+$ ]]; then
  die "--pull-shark-count must be a non-negative integer."
fi

USER_LOGIN="$(gh api user --jq .login)"
USER_ID="$(gh api user --jq .id)"
USER_NOREPLY="${USER_ID}+${USER_LOGIN}@users.noreply.github.com"
DEFAULT_BRANCH="$(gh repo view "$REPO" --json defaultBranchRef --jq .defaultBranchRef.name)"
[[ -n "$DEFAULT_BRANCH" ]] || die "Repository $REPO has no default branch yet. Push an initial commit first."

log "Authenticated user: $USER_LOGIN (id: $USER_ID)"
log "Target repository:  $REPO (default branch: $DEFAULT_BRANCH)"

if [[ "$DRY_RUN" == "true" ]]; then
  log "[DRY RUN] Quickdraw=$DO_QUICKDRAW, PullShark=$DO_PULL_SHARK ($PULL_SHARK_COUNT PRs), YOLO=$DO_YOLO (branch_protection=$USE_BRANCH_PROTECTION), Coauthor=${COAUTHOR:-none}"
  exit 0
fi

claim_quickdraw() {
  log "Claiming Quickdraw: creating and closing an issue within 5 minutes..."
  local issue_url
  issue_url="$(gh issue create -R "$REPO" \
    --title "Quickdraw: Automated Badge Trigger" \
    --body "Opened and closed automatically within 5 minutes by claim_badges.sh.")"
  sleep 2
  gh issue close "$issue_url" -R "$REPO" --reason completed \
    --comment "Closed automatically within 5 minutes for Quickdraw."
  log "Quickdraw issue closed: $issue_url"
}

enable_temp_branch_protection() {
  # Temporarily require 1 approving review with enforce_admins=false so an
  # admin merge without review reliably exercises the YOLO achievement path.
  local existing
  existing="$(gh api "repos/$REPO/branches/$DEFAULT_BRANCH/protection" 2>/dev/null || true)"
  if [[ -n "$existing" ]]; then
    log "Existing branch protection detected on $DEFAULT_BRANCH; leaving policy untouched."
    return 0
  fi

  log "Applying temporary branch protection (1 required review, admin bypass enabled)..."
  gh api -X PUT "repos/$REPO/branches/$DEFAULT_BRANCH/protection" \
    -H "Accept: application/vnd.github+json" \
    --input - >/dev/null <<'JSON'
{
  "required_status_checks": null,
  "enforce_admins": false,
  "required_pull_request_reviews": {
    "required_approving_review_count": 1
  },
  "restrictions": null
}
JSON
  PROTECTION_APPLIED=true
}

create_and_merge_pr() {
  local index="$1"
  local use_admin="$2"
  local branch_name="badge-batch-${USER_LOGIN}-$(date +%s)-${index}"
  local stamp_file=".badge-batches/${USER_LOGIN}-runs.log"

  git checkout -B "$branch_name" "origin/$DEFAULT_BRANCH" >/dev/null 2>&1
  mkdir -p .badge-batches
  printf '%s | user=%s | batch=%s\n' "$(date -u +%Y-%m-%dT%H:%M:%SZ)" "$USER_LOGIN" "$index" >> "$stamp_file"
  git add "$stamp_file"

  if [[ -n "$COAUTHOR" ]]; then
    git commit -m "chore(badges): batch #${index} for ${USER_LOGIN}" -m "Co-authored-by: ${COAUTHOR}" >/dev/null
  else
    git commit -m "chore(badges): batch #${index} for ${USER_LOGIN}" >/dev/null
  fi

  git push -u origin "$branch_name" >/dev/null 2>&1

  local pr_url
  pr_url="$(gh pr create -R "$REPO" \
    --base "$DEFAULT_BRANCH" \
    --head "$branch_name" \
    --title "chore(badges): automated batch #${index}" \
    --body "Automated PR #${index} created by claim_badges.sh.")"

  if [[ "$use_admin" == "true" ]]; then
    gh pr merge "$pr_url" -R "$REPO" --merge --admin --delete-branch >/dev/null
  else
    gh pr merge "$pr_url" -R "$REPO" --merge --delete-branch >/dev/null
  fi

  git fetch --depth 1 origin "+${DEFAULT_BRANCH}:refs/remotes/origin/${DEFAULT_BRANCH}" >/dev/null 2>&1
  log "Merged PR #${index}: $pr_url"
}

if [[ "$DO_QUICKDRAW" == "true" ]]; then
  claim_quickdraw
fi

TOTAL_PRS=0
if [[ "$DO_PULL_SHARK" == "true" ]]; then
  TOTAL_PRS="$PULL_SHARK_COUNT"
fi
if [[ "$DO_YOLO" == "true" && "$TOTAL_PRS" -lt 1 ]]; then
  TOTAL_PRS=1
fi

if [[ "$TOTAL_PRS" -gt 0 ]]; then
  WORK_DIR="$(mktemp -d)"
  log "Cloning shallow working copy of $REPO into $WORK_DIR..."
  git clone --depth 1 "https://github.com/${REPO}.git" "$WORK_DIR/repo" >/dev/null 2>&1
  cd "$WORK_DIR/repo"
  git config user.name "$USER_LOGIN"
  git config user.email "$USER_NOREPLY"

  # Ensure gh authentication works for git push
  gh auth setup-git >/dev/null 2>&1 || true

  if [[ "$DO_YOLO" == "true" && "$USE_BRANCH_PROTECTION" == "true" ]]; then
    enable_temp_branch_protection
  fi

  for i in $(seq 1 "$TOTAL_PRS"); do
    admin_flag="false"
    if [[ "$DO_YOLO" == "true" && "$PROTECTION_APPLIED" == "true" ]]; then
      admin_flag="true"
    fi
    create_and_merge_pr "$i" "$admin_flag"
    sleep 1
  done
fi

log "Done! Triggered self-claimable badges on $REPO for $USER_LOGIN."
log "Note: Pull Shark and YOLO may take from a few minutes up to 24-48h to appear on https://github.com/$USER_LOGIN."
if [[ -z "$COAUTHOR" ]]; then
  log "Tip: Re-run with --coauthor \"Friend <id+friend@users.noreply.github.com>\" to unlock Pair Extraordinaire."
fi
