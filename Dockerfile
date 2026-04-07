# ============================================================
# codex-runner Container
# Version: 0.5
# ============================================================
# Tech Stack:
#   - Node.js 20 (LTS)
#   - Python 3 + pip
#   - .NET 8.0 SDK (LTS)
#   - .NET 9.0 SDK (STS)
#   - .NET 10.0 SDK (STS / preview depending on channel state)
#   - Git
#   - Codex CLI (npm global)
#   - Build tools (gcc, make, etc.)
# ============================================================
FROM node:20-bookworm

LABEL org.agenticai.project="codex-runner"
LABEL org.agenticai.version="0.5"
LABEL org.agenticai.description="Codex CLI runner container"

# ── System dependencies ──────────────────────────────────────
RUN apt-get update && apt-get install -y --no-install-recommends \
    git \
    curl \
    jq \
    build-essential \
    python3 \
    python3-pip \
    ca-certificates \
    openssh-client \
    && rm -rf /var/lib/apt/lists/*

# ── .NET SDK (8.0 LTS + 9.0 STS + 10.0) ───────────────────
RUN curl -sSL https://dot.net/v1/dotnet-install.sh -o /tmp/dotnet-install.sh \
    && chmod +x /tmp/dotnet-install.sh \
    && /tmp/dotnet-install.sh --channel 8.0 --install-dir /usr/share/dotnet \
    && /tmp/dotnet-install.sh --channel 9.0 --install-dir /usr/share/dotnet \
    && /tmp/dotnet-install.sh --channel 10.0 --install-dir /usr/share/dotnet \
    && ln -s /usr/share/dotnet/dotnet /usr/local/bin/dotnet \
    && rm /tmp/dotnet-install.sh

# ── Codex CLI ────────────────────────────────────────────────
RUN npm install -g @openai/codex

# ── Runtime directories ─────────────────────────────────────
RUN mkdir -p /root/.codex /workspace /prompts /references

# ── Playwright (optional — uncomment if needed) ─────────────
# RUN npx playwright install --with-deps chromium

# ── Workspace layout ────────────────────────────────────────
#   /workspace        → active repo (RW mount from host)
#   /references       → read-only docs, other repos
#   /prompts          → project prompt & spec files (RO)
WORKDIR /workspace

# ── Entrypoint ───────────────────────────────────────────────
COPY entrypoint.sh /usr/local/bin/entrypoint.sh
RUN chmod +x /usr/local/bin/entrypoint.sh

ENTRYPOINT ["/usr/local/bin/entrypoint.sh"]
