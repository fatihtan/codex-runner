#!/bin/bash
set -euo pipefail

# ============================================================
# codex-runner Entrypoint
# ============================================================

require_env() {
  local variable_name="$1"
  if [ -z "${!variable_name:-}" ]; then
    echo "[FATAL] Required environment variable is missing: ${variable_name}"
    exit 1
  fi
}

echo "═══════════════════════════════════════════════"
echo " codex-runner"
echo "═══════════════════════════════════════════════"

# ── 1. Required environment ─────────────────────────────────
require_env "GIT_USER_NAME"
require_env "GIT_USER_EMAIL"
require_env "OPENAI_BASE_URL"
require_env "CODEX_MODEL"

# ── 2. Git Identity ─────────────────────────────────────────
git config --global user.name  "$GIT_USER_NAME"
git config --global user.email "$GIT_USER_EMAIL"

# Committer identity (falls back to user if not set)
git config --global committer.name  "${GIT_COMMITTER_NAME:-$GIT_USER_NAME}"
git config --global committer.email "${GIT_COMMITTER_EMAIL:-$GIT_USER_EMAIL}"

echo "[OK] Git identity: $GIT_USER_NAME <$GIT_USER_EMAIL>"

# ── 3. Git safe directory ───────────────────────────────────
# Avoid git ownership mismatch on mounted directories
git config --global --add safe.directory /workspace

# ── 4. Codex config ─────────────────────────────────────────
CODEX_HOME_DIR="${CODEX_HOME:-/root/.codex}"
CODEX_CONFIG_PATH="$CODEX_HOME_DIR/config.toml"
CODEX_MODEL_VALUE="$CODEX_MODEL"
API_BASE="$OPENAI_BASE_URL"
CODEX_APPROVAL_POLICY_VALUE="${CODEX_APPROVAL_POLICY:-on-request}"
CODEX_SANDBOX_MODE_VALUE="${CODEX_SANDBOX_MODE:-workspace-write}"
CODEX_ENABLE_NETWORK_VALUE="${CODEX_ENABLE_NETWORK:-true}"

mkdir -p "$CODEX_HOME_DIR"

cat > "$CODEX_CONFIG_PATH" <<CONFIG
model = "$CODEX_MODEL_VALUE"
model_provider = "openai"
openai_base_url = "$API_BASE"
approval_policy = "$CODEX_APPROVAL_POLICY_VALUE"
sandbox_mode = "$CODEX_SANDBOX_MODE_VALUE"

[sandbox_workspace_write]
network_access = $CODEX_ENABLE_NETWORK_VALUE
writable_roots = ["/workspace"]
CONFIG

if [ -f "/prompts/instructions.md" ]; then
  cat >> "$CODEX_CONFIG_PATH" <<CONFIG
model_instructions_file = "/prompts/instructions.md"
CONFIG
fi

echo "[OK] Codex config written: $CODEX_CONFIG_PATH"
echo "[INFO] Codex model: $CODEX_MODEL_VALUE"
echo "[INFO] Approval policy: $CODEX_APPROVAL_POLICY_VALUE"
echo "[INFO] Sandbox mode: $CODEX_SANDBOX_MODE_VALUE"
echo "[INFO] Workspace-write network: $CODEX_ENABLE_NETWORK_VALUE"

# ── 5. API Connectivity Check ───────────────────────────────
echo "[CHECK] API endpoint: $API_BASE"

if curl -sf "${API_BASE}/models" > /dev/null 2>&1; then
  echo "[OK] API reachable"
  MODEL_LIST=$(curl -sf "${API_BASE}/models" | jq -r '.data[].id' 2>/dev/null || echo "parse error")
  echo "[INFO] Available models: $MODEL_LIST"
else
  echo "[WARN] API not reachable at $API_BASE — continuing anyway"
fi

# ── 6. Workspace Check ──────────────────────────────────────
if [ -d "/workspace/.git" ]; then
  BRANCH=$(git -C /workspace branch --show-current 2>/dev/null || echo "detached")
  COMMIT=$(git -C /workspace rev-parse --short HEAD 2>/dev/null || echo "no commits")
  echo "[OK] Repo mounted: branch=$BRANCH commit=$COMMIT"
else
  echo "[INFO] No git repo at /workspace — init or clone needed"
fi

# ── 7. Reference mounts ─────────────────────────────────────
if [ -d "/references" ] && [ "$(ls -A /references 2>/dev/null)" ]; then
  echo "[OK] Reference dirs:"
  ls -1 /references | sed 's/^/     /'
fi

if [ -d "/prompts" ] && [ "$(ls -A /prompts 2>/dev/null)" ]; then
  echo "[OK] Prompt files:"
  ls -1 /prompts | sed 's/^/     /'
fi

echo "═══════════════════════════════════════════════"

# ── 8. Run ──────────────────────────────────────────────────
export GIT_AUTHOR_NAME="$GIT_USER_NAME"
export GIT_AUTHOR_EMAIL="$GIT_USER_EMAIL"
export GIT_COMMITTER_NAME="${GIT_COMMITTER_NAME:-$GIT_USER_NAME}"
export GIT_COMMITTER_EMAIL="${GIT_COMMITTER_EMAIL:-$GIT_USER_EMAIL}"

echo "[OK] Effective Git author: $GIT_AUTHOR_NAME <$GIT_AUTHOR_EMAIL>"
echo "[OK] Effective Git committer: $GIT_COMMITTER_NAME <$GIT_COMMITTER_EMAIL>"

# If arguments passed → run them (e.g. codex "do something")
# If no arguments    → interactive shell
if [ $# -gt 0 ]; then
  echo "[RUN] $*"
  exec "$@"
else
  echo "[SHELL] Interactive mode — type 'codex' to start"
  exec /bin/bash
fi
