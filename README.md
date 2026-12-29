# Full-stack template

Generate a FastAPI and React monorepo with a working PostgreSQL example, a generated TypeScript client, local checks and independent application releases.

## Create a project

Install Git, [uv](https://docs.astral.sh/uv/), [mise](https://mise.jdx.dev/) and Docker with Compose. Activate mise in your shell.

See the generated [README](template/README.md.jinja) for application and board configuration.

## First release example

### 1. Create an empty repository

Create a private [GitHub repository](https://github.com/new) named `orbit` without a README, `.gitignore` or license. Replace `YOUR_LOGIN` below.

```bash
cd ~
URL="https://github.com/YOUR_LOGIN/orbit"
```

### 2. Generate the project

Use the latest template commit without prompts:

```bash
uvx copier==9.19.2 copy --defaults --vcs-ref=HEAD \
  -d project_name=orbit \
  -d repository_url="$URL" \
  -d board_kind=none \
  gh:bifenbecker/fullstack-template orbit
```

Or answer the prompts using the new repository URL without `.git`:

```bash
uvx copier==9.19.2 copy gh:bifenbecker/fullstack-template orbit
```

```bash
cd ~/orbit
git init -b main
git remote add origin "$URL.git"
git remote -v
```

### 3. Set up the environment

```bash
test -e .env || sed "s/_DB__PASSWORD=$/_DB__PASSWORD=$(openssl rand -hex 24)/" .env.example > .env
mise install --monorepo --locked
gh auth login --git-protocol https --web
gh auth setup-git
mise run setup
mise doctor project
```

### 4. Run the application

```bash
mise run dev
```

Create a record in the [web app](http://127.0.0.1:5173), reload the page and check [Swagger UI](http://127.0.0.1:8000/docs). Stop the servers with `Ctrl+C`.

### 5. Push the first commit

Include `.copier-answers.yml` for future template updates. Keep `.env` out of Git.

```bash
mise run openapi
git add -A
git status --short
git commit -m "feat: initialize the application"
git push -u origin main
```

### 6. Work on a task with Worktrunk

Enable [Worktrunk shell integration](https://worktrunk.dev/shell-integration/) so `wt switch` changes directories. For the current Bash session:

```bash
eval "$(wt config shell init bash)"
wt switch --create feat/page-title --base main
wt step copy-ignored --from main
wt list
```

Add `Orbit` to `document.title` in `apps/frontend/src/app/main.tsx`. `ship` runs verification and uses the configured local agent to draft the PR.

```bash
git add apps/frontend/src/app/main.tsx
git commit -m "feat: include the project name in the page title"
mise run ship
mise run request-ready
```

### 7. Merge the task into main

After CI passes and reviewers approve:

```bash
gh pr merge feat/page-title --squash --match-head-commit "$(git rev-parse HEAD)"
```

Once GitHub has merged the PR:

```bash
wt switch main
git pull --ff-only origin main
wt remove feat/page-title
```

### 8. Prepare the releases

For manual releases, disable the `Release` workflow once in the new repository. This requires Actions write access. `CD` stays enabled to publish Docker images on tag pushes. Use a GitHub account that can create PRs, tags and releases.

```bash
gh workflow disable Release
mise run release backend 0.1.0
mise run release frontend 0.1.0
gh pr list --base main
```

### 9. Merge the release PRs

Review the version and changelog changes, CI results and approvals. Wait for each merge to complete before proceeding.

```bash
BACKEND_PR=$(gh pr view release/backend/v0.1.0 --json number --jq .number)
gh pr merge "$BACKEND_PR" --squash --delete-branch
```

```bash
FRONTEND_PR=$(gh pr view release/frontend/v0.1.0 --json number --jq .number)
gh pr merge "$FRONTEND_PR" --squash --delete-branch
```

### 10. Publish both releases manually

Continue in the same terminal. `release-publish` tags the current `HEAD`, so check out each PR's merge commit before publishing.

```bash
git pull --ff-only origin main
git switch --detach "$(gh pr view "$BACKEND_PR" --json mergeCommit --jq .mergeCommit.oid)" &&
  mise run release-publish backend
git switch --detach "$(gh pr view "$FRONTEND_PR" --json mergeCommit --jq .mergeCommit.oid)" &&
  mise run release-publish frontend
git switch main
git fetch --tags origin
gh release view backend/v0.1.0
gh release view frontend/v0.1.0
```

## Update a project

Start from a clean working tree on a new branch.

```sh
uvx copier==9.19.2 update
git status
```
