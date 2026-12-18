import fs from "node:fs";
import path from "node:path";

export interface SkillInputSpec {
  field: string;
  detail: string;
}

export interface WorkflowStepSpec {
  stepTitle: string;
  actions: string[];
}

export interface SkillSpecification {
  id: string;
  slug: string;
  title: string;
  description: string;
  category: string;
  language: string;
  inputsRequired: SkillInputSpec[];
  workflowSteps: WorkflowStepSpec[];
  rules: string[];
  pitfalls: string[];
  checklist: string[];
}

export interface ValidationSummary {
  slug: string;
  ready: boolean;
  readinessPercent: number;
  presentFields: string[];
  missingFields: string[];
}

export const SKILL_SPEC: SkillSpecification = {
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
};

export function createInputTemplate(): Record<string, string> {
  const template: Record<string, string> = {};
  for (const item of SKILL_SPEC.inputsRequired) {
    template[item.field] = "";
  }
  return template;
}

export function validateSkillInput(payload: Record<string, unknown>): ValidationSummary {
  const presentFields: string[] = [];
  const missingFields: string[] = [];
  for (const item of SKILL_SPEC.inputsRequired) {
    const raw = payload[item.field];
    const hasValue = raw !== undefined && raw !== null && String(raw).trim().length > 0;
    if (hasValue) presentFields.push(item.field);
    else missingFields.push(item.field);
  }
  const total = SKILL_SPEC.inputsRequired.length;
  const readinessPercent = total > 0 ? Math.round((presentFields.length / total) * 1000) / 10 : 100;
  return { slug: SKILL_SPEC.slug, ready: missingFields.length === 0, readinessPercent, presentFields, missingFields };
}

function runCli(): void {
  const args = process.argv.slice(2);
  if (args.includes("--checklist")) {
    console.log(SKILL_SPEC.checklist.map((item, idx) => `${idx + 1}. [ ] ${item}`).join("\n"));
    return;
  }
  const tplIdx = args.indexOf("--template");
  if (tplIdx !== -1 && args[tplIdx + 1]) {
    const outPath = path.resolve(args[tplIdx + 1]);
    fs.writeFileSync(outPath, JSON.stringify(createInputTemplate(), null, 2) + "\n", "utf8");
    console.log("Wrote template:", outPath);
    return;
  }
  const valIdx = args.indexOf("--validate");
  if (valIdx !== -1 && args[valIdx + 1]) {
    const parsed = JSON.parse(fs.readFileSync(path.resolve(args[valIdx + 1]), "utf8")) as Record<string, unknown>;
    const result = validateSkillInput(parsed);
    console.log(JSON.stringify(result, null, 2));
    if (!result.ready) process.exitCode = 2;
    return;
  }
  console.log(JSON.stringify({
    id: SKILL_SPEC.id,
    slug: SKILL_SPEC.slug,
    title: SKILL_SPEC.title,
    category: SKILL_SPEC.category,
    inputs: SKILL_SPEC.inputsRequired.map((x) => x.field),
  }, null, 2));
}

if (process.argv[1] && process.argv[1].endsWith("skill_runner.ts")) {
  runCli();
}
