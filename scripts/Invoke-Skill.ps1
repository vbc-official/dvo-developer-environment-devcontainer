<#
.SYNOPSIS
PowerShell runner for standalone skill repository dvo-developer-environment-devcontainer.
#>
[CmdletBinding()]
param(
    [ValidateSet('Info', 'Checklist', 'Template', 'Validate', 'InstallLocal', 'Playbook')]
    [string]$Mode = 'Info',
    [string]$Path = '',
    [string]$TargetDir = '.agents/skills/dvo-developer-environment-devcontainer'
)

$ErrorActionPreference = 'Stop'
$SkillId = '150'
$SkillSlug = 'dvo-developer-environment-devcontainer'
$RepoUrl = 'https://github.com/vbc-official/dvo-developer-environment-devcontainer.git'

$RequiredInputs = @(
    @{ Field = 'Tooling Matrix'; Detail = 'Languages, package managers, CLIs (terraform, kubectl, psql), and exact pinned versions.' },
    @{ Field = 'Preferred Approach'; Detail = 'DevContainers (Docker-based), Mise (lightweight host polyglot manager), or Nix Flakes.' },
    @{ Field = 'IDE & OS Targets'; Detail = 'VS Code, JetBrains, Neovim/CLI across macOS Apple Silicon, Windows WSL2, and Linux.' },
    @{ Field = 'Onboarding Steps'; Detail = 'Env file creation, DB seeding, pre-commit hooks, and smoke-test verification.' }
)
$Checklist = @(
    'Version-pinned .devcontainer/devcontainer.json and/or .mise.toml / flake.nix',
    'Idempotent bootstrap script setting up deps, .env, and pre-commit hooks',
    'CI alignment using the same pinned tool versions',
    'Clean-rebuild onboarding test verified under 5 minutes'
)

$WorkflowSteps = @(
    @{ Step = 'Inventory and Pin All Toolchain Versions'; Actions = @('Audit CI workflows and READMEs to collect every required language runtime and CLI tool.', 'Pin exact versions in .mise.toml / .tool-versions or DevContainer features matching CI.') },
    @{ Step = 'Author DevContainer or Mise/Nix Configuration'; Actions = @('Create .devcontainer/devcontainer.json with pinned base image/features, non-root remoteUser, forwardedPorts, and recommended extensions.', 'Or configure .mise.toml / flake.nix with project env vars and task runners.') },
    @{ Step = 'Add Idempotent Bootstrap and Pre-Commit Hooks'; Actions = @('Wire postCreateCommand (or `mise run setup`) to install dependencies, copy .env.example if missing, and install pre-commit/gitleaks hooks.', 'Use named Docker volumes for node_modules/.venv/cargo caches in DevContainers to avoid slow bind-mount I/O.') },
    @{ Step = 'Align CI with the Same Version Source'; Actions = @('Configure CI to read versions from the same .mise.toml / .tool-versions / DevContainer image so local and CI never drift.', 'Test DevContainer build in CI using devcontainers/ci action on PRs touching .devcontainer/.') },
    @{ Step = 'Verify Clean-Machine Onboarding'; Actions = @('Rebuild from scratch (DevContainer Rebuild Without Cache or fresh Codespace) and time from clone to running tests.', 'Update README.md with a 3-step quickstart.') }
)
$Rules = @(
    'Single source of truth: CI and local dev must read the exact same tool version file.',
    'Idempotency rule: running the setup script twice in a row must succeed without clobbering user .env customizations.',
    'Target time-to-first-test < 5 minutes on a fresh machine.'
)

switch ($Mode) {
    'Info' {
        [PSCustomObject]@{
            Id = $SkillId
            Slug = $SkillSlug
            Title = 'Reproducible Onboarding with DevContainers, Nix, or Mise'
            Category = 'Cloud, DevOps & Platform'
            RequiredInputs = $RequiredInputs.Count
            ChecklistItems = $Checklist.Count
            CloneCommand = "git clone $RepoUrl $TargetDir"
        } | Format-List
    }
    'Checklist' {
        for ($i = 0; $i -lt $Checklist.Count; $i++) {
            Write-Output ("{0}. [ ] {1}" -f ($i + 1), $Checklist[$i])
        }
    }
    'Playbook' {
        Write-Output "Playbook for $SkillSlug ($SkillId)"
        for ($i = 0; $i -lt $WorkflowSteps.Count; $i++) {
            Write-Output ("{0}. {1}" -f ($i + 1), $WorkflowSteps[$i].Step)
            foreach ($act in $WorkflowSteps[$i].Actions) { Write-Output "   - $act" }
        }
        Write-Output "Rules:"
        foreach ($r in $Rules) { Write-Output "  * $r" }
    }
    'Template' {
        $outPath = if ($Path) { $Path } else { "$SkillSlug-input.json" }
        $tpl = [ordered]@{}
        foreach ($item in $RequiredInputs) { $tpl[$item.Field] = '' }
        $tpl | ConvertTo-Json -Depth 4 | Set-Content -Path $outPath -Encoding UTF8
        Write-Output "Created template at $outPath"
    }
    'Validate' {
        if (-not $Path -or -not (Test-Path $Path)) { throw "Provide an existing JSON file via -Path." }
        $payload = Get-Content -Path $Path -Raw -Encoding UTF8 | ConvertFrom-Json
        $missing = @()
        $present = @()
        foreach ($item in $RequiredInputs) {
            $f = $item.Field
            $val = $payload.$f
            if ($null -eq $val -or [string]::IsNullOrWhiteSpace([string]$val)) { $missing += $f } else { $present += $f }
        }
        [PSCustomObject]@{ Skill = $SkillSlug; Ready = ($missing.Count -eq 0); Present = $present; Missing = $missing } | ConvertTo-Json -Depth 4
        if ($missing.Count -gt 0) { exit 2 }
    }
    'InstallLocal' {
        git clone $RepoUrl $TargetDir
    }
}
