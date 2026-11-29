# Autonomous Coding Agent Prompt

Copy and paste the prompt below into any coding agent (Antigravity, Claude Code, Cursor, GitHub Copilot Agent, Codex, etc.) that has terminal access and an authenticated `gh` CLI session:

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
