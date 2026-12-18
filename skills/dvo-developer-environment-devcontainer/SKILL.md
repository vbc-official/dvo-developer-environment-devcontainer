---
name: dvo-developer-environment-devcontainer
description: >-
  Use when: New engineers spend 1-3 days fighting mismatched Node/Python/Go/Terraform versions and OS-specific native build errors. Standardizes local developer environments across macOS, Windows WSL2, and Linux using DevContainers, Mise, or Nix so new engineers ship code in minutes. Produces: Version-pinned .devcontainer/devcontainer.json and/or .mise.toml / flake.nix. | Kích hoạt khi cần: Chuẩn hóa môi trường lập trình với DevContainers, Nix và Mise - Đồng bộ môi trường phát triển cục bộ trên macOS, Windows WSL2 và Linux bằng DevContainers, Mise hoặc Nix giúp kỹ sư mới có thể viết và chạy code chỉ trong vài phút..
---

# Reproducible Onboarding with DevContainers, Nix, or Mise (Chuẩn hóa môi trường lập trình với DevContainers, Nix và Mise)

> **Language Rule / Quy tắc ngôn ngữ:** Respond in the user's language (English or Vietnamese) or bilingually when requested.
> **Category / Danh mục:** Cloud, DevOps & Platform | **Repository:** `vbc-official/dvo-developer-environment-devcontainer`
> **VI Summary:** Đồng bộ môi trường phát triển cục bộ trên macOS, Windows WSL2 và Linux bằng DevContainers, Mise hoặc Nix giúp kỹ sư mới có thể viết và chạy code chỉ trong vài phút.

## 1. When to Use / Khi nào kích hoạt
- New engineers spend 1-3 days fighting mismatched Node/Python/Go/Terraform versions and OS-specific native build errors.
- CI passes while local machines fail (or vice versa) due to tool version drift.
- Enabling zero-setup cloud workspaces (GitHub Codespaces, Gitpod) alongside local VS Code / JetBrains / terminal workflows.

## 2. Core Principles & Standards / Nguyên tắc & Tiêu chuẩn
- Pin every runtime, CLI tool, and formatter version in a single version-controlled file (.mise.toml, devcontainer.json, or flake.nix) matching CI.
- Automate bootstrapping with a single idempotent setup command (postCreateCommand or mise install) that is safe to re-run.
- Keep container mounts fast on macOS/Windows (use named volumes for heavy package caches or WSL2 native filesystem).

## 3. Required Inputs / Dữ liệu đầu vào
| Input Field | Requirement & Format |
| :--- | :--- |
| **Tooling Matrix** | Languages, package managers, CLIs (terraform, kubectl, psql), and exact pinned versions. |
| **Preferred Approach** | DevContainers (Docker-based), Mise (lightweight host polyglot manager), or Nix Flakes. |
| **IDE & OS Targets** | VS Code, JetBrains, Neovim/CLI across macOS Apple Silicon, Windows WSL2, and Linux. |
| **Onboarding Steps** | Env file creation, DB seeding, pre-commit hooks, and smoke-test verification. |

## 4. Step-by-Step Workflow / Quy trình thực hiện
### Step 1: Inventory and Pin All Toolchain Versions
  - Audit CI workflows and READMEs to collect every required language runtime and CLI tool.
  - Pin exact versions in .mise.toml / .tool-versions or DevContainer features matching CI.

### Step 2: Author DevContainer or Mise/Nix Configuration
  - Create .devcontainer/devcontainer.json with pinned base image/features, non-root remoteUser, forwardedPorts, and recommended extensions.
  - Or configure .mise.toml / flake.nix with project env vars and task runners.

### Step 3: Add Idempotent Bootstrap and Pre-Commit Hooks
  - Wire postCreateCommand (or `mise run setup`) to install dependencies, copy .env.example if missing, and install pre-commit/gitleaks hooks.
  - Use named Docker volumes for node_modules/.venv/cargo caches in DevContainers to avoid slow bind-mount I/O.

### Step 4: Align CI with the Same Version Source
  - Configure CI to read versions from the same .mise.toml / .tool-versions / DevContainer image so local and CI never drift.
  - Test DevContainer build in CI using devcontainers/ci action on PRs touching .devcontainer/.

### Step 5: Verify Clean-Machine Onboarding
  - Rebuild from scratch (DevContainer Rebuild Without Cache or fresh Codespace) and time from clone to running tests.
  - Update README.md with a 3-step quickstart.

## 5. Rules, Formulas & Guardrails / Quy tắc kiểm soát
- Single source of truth: CI and local dev must read the exact same tool version file.
- Idempotency rule: running the setup script twice in a row must succeed without clobbering user .env customizations.
- Target time-to-first-test < 5 minutes on a fresh machine.

## 6. Common Pitfalls & Verification Checklist / Lỗi thường gặp & Checklist nghiệm thu
### Common Pitfalls to Avoid
- [!] Bind-mounting massive node_modules or vendor directories from macOS/Windows hosts into a DevContainer, causing 10x slower builds.
- [!] Using unpinned 'latest' DevContainer features, causing builds to break silently months later.
- [!] Forwarding host SSH keys or secrets insecurely instead of using the standard DevContainer SSH agent socket.

### Verification Checklist
- [ ] Version-pinned .devcontainer/devcontainer.json and/or .mise.toml / flake.nix
- [ ] Idempotent bootstrap script setting up deps, .env, and pre-commit hooks
- [ ] CI alignment using the same pinned tool versions
- [ ] Clean-rebuild onboarding test verified under 5 minutes
