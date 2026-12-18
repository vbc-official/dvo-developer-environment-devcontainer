#!/usr/bin/env bash
set -euo pipefail

SKILL_ID="150"
SKILL_SLUG="dvo-developer-environment-devcontainer"
REPO_URL="https://github.com/vbc-official/dvo-developer-environment-devcontainer.git"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

show_help() {
  cat <<EOF
Usage: bash scripts/quickstart.sh [--info | --inputs | --checklist | --template FILE | --validate FILE | --install DIR]
Skill: [${SKILL_ID}] ${SKILL_SLUG}
EOF
}

show_info() {
  printf 'Skill ID: %s\n' "${SKILL_ID}"
  printf 'Slug:     %s\n' "${SKILL_SLUG}"
  printf 'Repo:     %s\n' "${REPO_URL}"
}

show_inputs() {
  printf 'Required inputs for %s:\n' "${SKILL_SLUG}"
  printf '  - %s: %s\n' "Tooling Matrix" "Languages, package managers, CLIs (terraform, kubectl, psql), and exact pinned versions."
  printf '  - %s: %s\n' "Preferred Approach" "DevContainers (Docker-based), Mise (lightweight host polyglot manager), or Nix Flakes."
  printf '  - %s: %s\n' "IDE & OS Targets" "VS Code, JetBrains, Neovim/CLI across macOS Apple Silicon, Windows WSL2, and Linux."
  printf '  - %s: %s\n' "Onboarding Steps" "Env file creation, DB seeding, pre-commit hooks, and smoke-test verification."
}

show_checklist() {
  printf 'Verification checklist for %s:\n' "${SKILL_SLUG}"
  printf '%s\n' "1. [ ] Version-pinned .devcontainer/devcontainer.json and/or .mise.toml / flake.nix"
  printf '%s\n' "2. [ ] Idempotent bootstrap script setting up deps, .env, and pre-commit hooks"
  printf '%s\n' "3. [ ] CI alignment using the same pinned tool versions"
  printf '%s\n' "4. [ ] Clean-rebuild onboarding test verified under 5 minutes"
}

MODE="${1:---info}"
case "${MODE}" in
  --help|-h) show_help ;;
  --info) show_info ;;
  --inputs) show_inputs ;;
  --checklist) show_checklist ;;
  --template)
    OUT_FILE="${2:-input-template.json}"
    if command -v python >/dev/null 2>&1; then python "${SCRIPT_DIR}/run_skill.py" --template "${OUT_FILE}"; else node "${SCRIPT_DIR}/validate_skill.js" --template "${OUT_FILE}"; fi
    ;;
  --validate)
    IN_FILE="${2:?Missing input JSON file path}"
    if command -v python >/dev/null 2>&1; then python "${SCRIPT_DIR}/run_skill.py" --validate "${IN_FILE}"; else node "${SCRIPT_DIR}/validate_skill.js" --validate "${IN_FILE}"; fi
    ;;
  --install)
    TARGET_DIR="${2:-.agents/skills/${SKILL_SLUG}}"
    git clone "${REPO_URL}" "${TARGET_DIR}"
    ;;
  *)
    show_help
    exit 1
    ;;
esac
