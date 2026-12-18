#!/usr/bin/env python3
"""Python runner and input validator for dvo-developer-environment-devcontainer."""

import argparse
import json
import sys
from pathlib import Path
from typing import Any, Dict, List

SKILL_SPEC: Dict[str, Any] = json.loads(r"""{
  "id": "150",
  "slug": "dvo-developer-environment-devcontainer",
  "title": "Reproducible Onboarding with DevContainers, Nix, or Mise",
  "description": "Standardizes local developer environments across macOS, Windows WSL2, and Linux using DevContainers, Mise, or Nix so new engineers ship code in minutes.",
  "category": "Cloud, DevOps & Platform",
  "language": "en",
  "nd30Compliant": false,
  "inputsRequired": [
    {
      "field": "Tooling Matrix",
      "detail": "Languages, package managers, CLIs (terraform, kubectl, psql), and exact pinned versions."
    },
    {
      "field": "Preferred Approach",
      "detail": "DevContainers (Docker-based), Mise (lightweight host polyglot manager), or Nix Flakes."
    },
    {
      "field": "IDE & OS Targets",
      "detail": "VS Code, JetBrains, Neovim/CLI across macOS Apple Silicon, Windows WSL2, and Linux."
    },
    {
      "field": "Onboarding Steps",
      "detail": "Env file creation, DB seeding, pre-commit hooks, and smoke-test verification."
    }
  ],
  "workflowSteps": [
    {
      "stepTitle": "Inventory and Pin All Toolchain Versions",
      "actions": [
        "Audit CI workflows and READMEs to collect every required language runtime and CLI tool.",
        "Pin exact versions in .mise.toml / .tool-versions or DevContainer features matching CI."
      ]
    },
    {
      "stepTitle": "Author DevContainer or Mise/Nix Configuration",
      "actions": [
        "Create .devcontainer/devcontainer.json with pinned base image/features, non-root remoteUser, forwardedPorts, and recommended extensions.",
        "Or configure .mise.toml / flake.nix with project env vars and task runners."
      ]
    },
    {
      "stepTitle": "Add Idempotent Bootstrap and Pre-Commit Hooks",
      "actions": [
        "Wire postCreateCommand (or `mise run setup`) to install dependencies, copy .env.example if missing, and install pre-commit/gitleaks hooks.",
        "Use named Docker volumes for node_modules/.venv/cargo caches in DevContainers to avoid slow bind-mount I/O."
      ]
    },
    {
      "stepTitle": "Align CI with the Same Version Source",
      "actions": [
        "Configure CI to read versions from the same .mise.toml / .tool-versions / DevContainer image so local and CI never drift.",
        "Test DevContainer build in CI using devcontainers/ci action on PRs touching .devcontainer/."
      ]
    },
    {
      "stepTitle": "Verify Clean-Machine Onboarding",
      "actions": [
        "Rebuild from scratch (DevContainer Rebuild Without Cache or fresh Codespace) and time from clone to running tests.",
        "Update README.md with a 3-step quickstart."
      ]
    }
  ],
  "rules": [
    "Single source of truth: CI and local dev must read the exact same tool version file.",
    "Idempotency rule: running the setup script twice in a row must succeed without clobbering user .env customizations.",
    "Target time-to-first-test < 5 minutes on a fresh machine."
  ],
  "pitfalls": [
    "Bind-mounting massive node_modules or vendor directories from macOS/Windows hosts into a DevContainer, causing 10x slower builds.",
    "Using unpinned 'latest' DevContainer features, causing builds to break silently months later.",
    "Forwarding host SSH keys or secrets insecurely instead of using the standard DevContainer SSH agent socket."
  ],
  "checklist": [
    "Version-pinned .devcontainer/devcontainer.json and/or .mise.toml / flake.nix",
    "Idempotent bootstrap script setting up deps, .env, and pre-commit hooks",
    "CI alignment using the same pinned tool versions",
    "Clean-rebuild onboarding test verified under 5 minutes"
  ]
}""")


def build_template() -> Dict[str, str]:
    """Create starter JSON keyed by every required field."""
    return {item["field"]: "" for item in SKILL_SPEC["inputsRequired"]}


def validate_payload(payload: Dict[str, Any]) -> Dict[str, Any]:
    """Validate input JSON against required fields."""
    missing: List[str] = []
    present: List[str] = []
    for item in SKILL_SPEC["inputsRequired"]:
        field = item["field"]
        val = payload.get(field)
        if val is None or (isinstance(val, str) and not val.strip()):
            missing.append(field)
        else:
            present.append(field)
    total = len(SKILL_SPEC["inputsRequired"])
    score = round((len(present) / total) * 100, 1) if total else 100.0
    return {
        "skill": SKILL_SPEC["slug"],
        "ready": len(missing) == 0,
        "readinessPercent": score,
        "presentFields": present,
        "missingFields": missing,
    }


def render_runbook(payload: Dict[str, Any]) -> str:
    """Render structured Markdown runbook from supplied inputs."""
    lines = [
        f"# Runbook: [{SKILL_SPEC['id']}] {SKILL_SPEC['title']}",
        f"- Category: {SKILL_SPEC['category']}",
        "",
        "## Provided Inputs",
    ]
    for item in SKILL_SPEC["inputsRequired"]:
        field = item["field"]
        lines.append(f"- **{field}**: {payload.get(field, '<missing>')}")
    lines.append("")
    lines.append("## Workflow Steps")
    for idx, step in enumerate(SKILL_SPEC["workflowSteps"], start=1):
        lines.append(f"{idx}. **{step['stepTitle']}**")
        for act in step["actions"]:
            lines.append(f"   - {act}")
    lines.append("")
    lines.append("## Checklist")
    for chk in SKILL_SPEC["checklist"]:
        lines.append(f"- [ ] {chk}")
    return "\n".join(lines)


def main() -> int:
    parser = argparse.ArgumentParser(description=f"Runner for {SKILL_SPEC['slug']}")
    parser.add_argument("--info", action="store_true")
    parser.add_argument("--checklist", action="store_true")
    parser.add_argument("--template", metavar="FILE")
    parser.add_argument("--validate", metavar="FILE")
    parser.add_argument("--runbook", metavar="FILE")
    args = parser.parse_args()

    if args.template:
        out_path = Path(args.template)
        out_path.write_text(json.dumps(build_template(), indent=2, ensure_ascii=False) + "\n", encoding="utf-8")
        print(f"Wrote starter input template to {out_path}")
        return 0
    if args.validate:
        data = json.loads(Path(args.validate).read_text(encoding="utf-8"))
        report = validate_payload(data)
        print(json.dumps(report, indent=2, ensure_ascii=False))
        return 0 if report["ready"] else 2
    if args.runbook:
        data = json.loads(Path(args.runbook).read_text(encoding="utf-8"))
        print(render_runbook(data))
        return 0
    if args.checklist:
        for idx, chk in enumerate(SKILL_SPEC["checklist"], start=1):
            print(f"{idx}. [ ] {chk}")
        return 0

    print(json.dumps({
        "id": SKILL_SPEC["id"],
        "slug": SKILL_SPEC["slug"],
        "title": SKILL_SPEC["title"],
        "category": SKILL_SPEC["category"],
        "requiredInputCount": len(SKILL_SPEC["inputsRequired"]),
        "workflowStepCount": len(SKILL_SPEC["workflowSteps"]),
    }, indent=2, ensure_ascii=False))
    return 0


if __name__ == "__main__":
    sys.exit(main())
