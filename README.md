# codex-runner

`codex-runner` is an unofficial, community-maintained container image focused on running Codex CLI in a reproducible environment.

Docker Hub image:
- https://hub.docker.com/r/fatihtan/codex-runner

## What is included

- Node.js 20
- Python 3 + pip
- Git
- Codex CLI (`@openai/codex`, global npm install)
- .NET SDK 8.0, 9.0, and 10.0

## Quick start (public image)

```bash
docker pull docker.io/fatihtan/codex-runner:0.5.0
```

```bash
docker run --rm -it \
  -e GIT_USER_NAME=your-bot-name \
  -e GIT_USER_EMAIL=your-bot-email@example.com \
  -e OPENAI_BASE_URL=http://127.0.0.1:9100/v1 \
  -e CODEX_MODEL=your-model-id \
  -v "C:/path/to/your/target-repo:/workspace" \
  docker.io/fatihtan/codex-runner:0.5.0
```

Run a direct Codex prompt:

```bash
docker run --rm -it \
  -e GIT_USER_NAME=your-bot-name \
  -e GIT_USER_EMAIL=your-bot-email@example.com \
  -e OPENAI_BASE_URL=http://127.0.0.1:9100/v1 \
  -e CODEX_MODEL=your-model-id \
  -v "C:/path/to/your/target-repo:/workspace" \
  docker.io/fatihtan/codex-runner:0.5.0 \
  codex "inspect this repository"
```

## Local development workflow

1. Copy `env.example` to `.env`.
2. Fill your local values in `.env`.
3. Run with Docker Compose or `run.ps1`.

### Docker Compose

```bash
docker compose build
docker compose run codex-runner
```

### PowerShell launcher

```powershell
.\run.ps1
.\run.ps1 -Prompt "inspect the repo"
```

## Required runtime environment variables

- `GIT_USER_NAME`
- `GIT_USER_EMAIL`
- `OPENAI_BASE_URL`
- `CODEX_MODEL`

Optional variables are documented in `env.example`:
- `GIT_COMMITTER_NAME`
- `GIT_COMMITTER_EMAIL`
- `CODEX_APPROVAL_POLICY`
- `CODEX_SANDBOX_MODE`
- `CODEX_ENABLE_NETWORK`

## Verification commands

Run inside the container:

```bash
node --version
python3 --version
codex --version
dotnet --list-sdks
```

Expected `.NET` output: SDK lines for **8.x**, **9.x**, and **10.x**.

## Repository layout

- `Dockerfile` - image build definition
- `entrypoint.sh` - runtime initialization (git identity + Codex config)
- `docker-compose.yml` - compose workflow for local iterative use
- `run.ps1` - PowerShell convenience runner
- `env.example` - environment template
- `.github/workflows/pr-ci.yml` - pull-request CI smoke validation
- `docs/ci.md` - CI behavior details
