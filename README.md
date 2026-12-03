# GenX Sysadmin Practical Lab — Starter Repository

Read `ASSIGNMENT.md` for full requirements, AI tooling & verification policy, constraints, and submission deliverables.

## Quick Start
1. Ensure Docker Engine + Docker Compose v2 (`docker compose version`) and `bash` 5+ are installed on Ubuntu 24.04 (or compatible Linux host).
2. Initialize a local Git repository so your incremental commits are preserved in your submission:
   ```bash
   git init && git add . && git commit -m "chore: initial starter lab"
   ```
3. Add local host entries to `/etc/hosts` for testing:
   ```text
   127.0.0.1 auth.genx.local metrics.genx.local n8n.genx.local
   ```
4. Bring up the starter stacks:
   ```bash
   docker network create internal_ops_net || true
   docker compose -f stack/compose.ops.yml -f stack/compose.metrics.yml -f stack/compose.ai.yml up -d
   ```
5. Inspect running containers, networks, logs, and exposed ports, then work through Modules 1–4 in `ASSIGNMENT.md`.
