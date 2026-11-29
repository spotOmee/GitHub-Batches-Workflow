# GitHub-Batches-Workflow

**You don't need to do anything.** This repository is an autonomous tool that handles the entire GitHub profile badge-claiming pipeline for you—from creating and closing issues in seconds to branching, opening pull requests, bypassing review policies safely, merging batches, and cleaning up afterward.

---

## How It Works

Instead of manually creating branches, opening pull requests, toggling branch-protection settings, and closing issues by hand, **GitHub-Batches-Workflow** automates the exact repository events GitHub's Achievements engine listens for:

1. **Identity Binding**: Automatically detects your GitHub username and numeric ID (`<id>+<login>@users.noreply.github.com`) so every commit, issue, and pull request is guaranteed to credit your personal profile.
2. **Quickdraw Trigger**: Opens an issue in your target repository and closes it within seconds (well under the 5-minute threshold).
3. **YOLO Trigger**: Temporarily applies a branch protection rule requiring 1 review (`enforce_admins: false`), opens a pull request, merges it without waiting for a review using admin bypass (`--admin`), and automatically deletes the temporary branch protection rule on exit.
4. **Pull Shark Batching**: Creates and merges `N` pull requests (`2` for Default, `16` for Bronze, etc.) cleanly into the default branch and deletes temporary branches after merge.
5. **Pair Extraordinaire Hook (Optional)**: When supplied with a collaborator's `Co-authored-by:` trailer, embeds the co-author trailer cleanly in each PR commit.

> **Important Note on GitHub Actions Tokens**: GitHub's default `GITHUB_TOKEN` acts as `github-actions[bot]`, so actions taken with `GITHUB_TOKEN` credit the bot instead of your personal profile. That is why this tool runs either via your own authenticated `gh` CLI (locally or through an AI coding agent) or via GitHub Actions using a `USER_PAT` repository secret.

---

## Available GitHub Badges & How to Get Them

### 1. Fully Automated Solo Badges (Claimed Automatically by This Tool)

| Badge | Tiers | Criteria | How This Tool Claims It |
|---|---|---|---|
| **Quickdraw** | Single | Close an issue or PR within **5 minutes** of opening it. | Opens an issue and closes it ~2 seconds later via `gh issue create` + `gh issue close`. |
| **Pull Shark** | Default (`2`), Bronze (`16`), Silver (`128`), Gold (`1,024`) | Have `2+` Pull Requests merged into the default branch. | Creates branches, pushes commits, opens PRs, and merges them automatically (`--pull-shark-count 2` or `16`). |
| **YOLO** | Single | Merge your own PR **without a code review**. | Temporarily requires 1 review on the default branch, merges your PR with `--admin` without review, and restores branch rules. |

### 2. Automated with a Collaborator / Second Account

| Badge | Tiers | Criteria | Steps to Get It |
|---|---|---|---|
| **Pair Extraordinaire** | Default (`1`), Bronze (`10`), Silver (`24`), Gold (`48`) | Co-author a commit in a merged PR with **another real GitHub user** (bots and self-co-authoring are ignored). | 1. Add a collaborator or get another GitHub user's numeric ID (`gh api users/USERNAME --jq .id`).<br>2. Pass `--coauthor "Username <id+Username@users.noreply.github.com>"` to `claim_badges.sh` (or the `coauthor_trailer` workflow input). |

### 3. Community, Program & External Badges (Manual / Organic Steps)

| Badge | Category | Criteria & Steps to Get It |
|---|---|---|
| **Galaxy Brain** | Achievement (`2 / 8 / 16 / 32`) | Answer questions in **public repository Discussions (Q&A)** and have the original poster or maintainer click **Mark as answer**. *(You cannot mark your own answer on your own discussion, and GitHub disabled achievements in `orgs/community/discussions` in Feb 2024.)* |
| **Starstruck** | Achievement (`16 / 128 / 512 / 4,096`) | Own a **single** public repository that receives **16+ stars** from other GitHub users. |
| **Developer Program Member** | Profile Highlight *(Free)* | Build or maintain an integration using the GitHub API and register for free at `https://github.com/developer/register` while logged in with a support email. |
| **PRO** | Profile Highlight | Included with GitHub Pro (**free for verified students** via the GitHub Student Developer Pack). |
| **GitHub Campus Expert / Security Bug Bounty Hunter / GitHub Stars** | Profile Highlights *(Free)* | Earned by completing Campus Expert training, reporting valid vulnerabilities via GitHub's Bug Bounty program, or receiving a GitHub Stars nomination. |

### 4. Paid, Retired, Internal, or Disabled Badges (Not Claimable Free)

- **Public Sponsor**: Requires financially sponsoring a developer/org via GitHub Sponsors.
- **Finishing Touch**: Requires merged PRs classified as improving GitHub's own UI quality.
- **Arctic Code Vault Contributor** & **Mars 2020 Contributor**: Historical snapshots (2020 & 2021) — permanently retired.
- **Proxima Pioneer / Staffshipper / Staffuser**: GitHub internal staff only.
- **Heart On Your Sleeve / Open Sourcerer**: Currently disabled by GitHub.

---

## Copy-Paste Coding Agent Prompt

You don't need to write commands yourself—open this repo (or any workspace) in your code editor and **copy-paste this prompt into your coding agent** (Antigravity, Claude Code, Cursor, Copilot Agent, Codex, etc.). Also available standalone in [`AGENT_PROMPT.md`](./AGENT_PROMPT.md):

```text
You don't need to ask me for confirmation on routine steps—run autonomously using my authenticated GitHub CLI (`gh`) and `git`:

1. Verify my GitHub CLI authentication (`gh auth status`), login username, and numeric user ID (`gh api user --jq '{login, id}'`), and configure git commits to use `<id>+<login>@users.noreply.github.com` so all activity credits my profile.
2. Check if I have a target repository (`<OWNER/REPO>` or create a new public repository like `<login>/github-badges-sandbox` with an initial `main` branch if none is specified).
3. Claim **Quickdraw**: Open an issue in that repository via `gh issue create` and close it within 5 minutes via `gh issue close`.
4. Claim **YOLO** and **Pull Shark**:
   - Temporarily apply branch protection on the default branch requiring 1 approving PR review with `enforce_admins: false`.
   - Create at least 2 branches (or 16 if I ask for Pull Shark Bronze), commit a timestamped log entry on each, push with `git push -u`, open Pull Requests via `gh pr create`, and merge them without review using `gh pr merge --merge --admin --delete-branch`.
   - Remove the temporary branch protection rule immediately afterward (`DELETE /repos/<owner>/<repo>/branches/<default>/protection`).
5. Optional — **Pair Extraordinaire**: If I provide a collaborator's GitHub username and numeric ID, include `Co-authored-by: <Name> <<id>+<username>@users.noreply.github.com>` (preceded by a blank line) in the PR commit messages before merging.
6. Verify my profile (`https://github.com/<login>`) and report which badges were triggered immediately vs. pending GitHub's async sync (up to 24–48h), along with manual steps for badges that require external users (**Galaxy Brain**, **Starstruck**) or web registration (**Developer Program Member**).
```

---

## Step-by-Step Usage (CLI or GitHub Actions)

### Option A: One-Command Local CLI (Fastest, Zero Secrets)

1. Make sure [`gh`](https://cli.github.com/) is installed and logged in (`gh auth login`).
2. Clone this repository shallowly and run the script:
   ```bash
   git clone --depth 1 https://github.com/spotOmee/GitHub-Batches-Workflow.git
   cd GitHub-Batches-Workflow
   bash scripts/claim_badges.sh --repo <YOUR_USERNAME>/<YOUR_REPO>
   ```
3. Useful options:
   - **Unlock Pull Shark Bronze (16 PRs)**:
     ```bash
     bash scripts/claim_badges.sh --repo <YOUR_USERNAME>/<YOUR_REPO> --pull-shark-count 16
     ```
   - **Also unlock Pair Extraordinaire** (replace with your collaborator's info):
     ```bash
     bash scripts/claim_badges.sh --repo <YOUR_USERNAME>/<YOUR_REPO> \
       --coauthor "FriendName <123456+FriendName@users.noreply.github.com>"
     ```
   - **Preview without modifying GitHub**:
     ```bash
     bash scripts/claim_badges.sh --repo <YOUR_USERNAME>/<YOUR_REPO> --dry-run
     ```

### Option B: Autonomous GitHub Actions Workflow (`workflow_dispatch`)

1. Fork or create a repository from **GitHub-Batches-Workflow**.
2. Create a Personal Access Token (classic `repo` scope, or fine-grained with **Contents**, **Issues**, **Pull requests**, and **Administration** Read & Write) and save it in your repository at **Settings -> Secrets and variables -> Actions -> New repository secret** named **`USER_PAT`**.
3. Open the **Actions** tab -> select **Claim GitHub Badges** -> click **Run workflow** -> choose your options (`claim_quickdraw`, `pull_shark_prs`: `2` or `16`, `claim_yolo`, optional `coauthor_trailer`).

---

## Profile Visibility & Sync Tips

- **Sync Delay**: **Quickdraw** usually unlocks within seconds to a few minutes. **Pull Shark**, **YOLO**, and **Pair Extraordinaire** are processed by GitHub's asynchronous batch jobs and can take anywhere from a few minutes up to **24–48 hours** to appear on your profile.
- **Show Achievements & Private Activity**: Ensure **Show Achievements on my profile** (and **Include private contributions on my profile** if running on a private repo) is checked in [GitHub Profile Settings](https://github.com/settings/profile).
