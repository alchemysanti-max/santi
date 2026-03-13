#Requires -Version 5.1

<#
.SYNOPSIS
Santi Installer for Windows

.DESCRIPTION
Installs the Santi skill, sub-skills, agents, and reference files
for Claude Code on Windows systems.
#>

$ErrorActionPreference = "Stop"

function Main {
    $SkillDir = Join-Path $env:USERPROFILE ".claude\skills\santi"
    $AgentDir = Join-Path $env:USERPROFILE ".claude\agents"
    $RepoUrl = "https://github.com/alchemysanti-max/santi"

    Write-Host "=================================="
    Write-Host " Santi - Installer"
    Write-Host " Claude Code Skill"
    Write-Host "=================================="
    Write-Host ""

    # Check prerequisites
    if (-not (Get-Command git -ErrorAction SilentlyContinue)) {
        Write-Host "X Git is required but not installed." -ForegroundColor Red
        exit 1
    }
    Write-Host "OK Git detected" -ForegroundColor Green

    # Create directories
    New-Item -ItemType Directory -Path (Join-Path $SkillDir "references") -Force | Out-Null
    New-Item -ItemType Directory -Path $AgentDir -Force | Out-Null

    # Clone to temp directory
    $TempDir = Join-Path $env:TEMP "santi-install-$(Get-Random)"
    Write-Host "Downloading Santi..."

    try {
        # Temporarily allow stderr (git writes progress to stderr — treated as error in PS 5.1)
        $ErrorActionPreference = "Continue"
        git clone --depth 1 $RepoUrl "$TempDir\santi" 2>&1 | Out-Null
        $ErrorActionPreference = "Stop"
        if ($LASTEXITCODE -ne 0) { throw "Git clone failed" }

        # Copy main skill + references
        Write-Host "Installing skill files..."
        if (Test-Path "$TempDir\santi\SKILL.md") {
            Copy-Item "$TempDir\santi\SKILL.md" -Destination "$SkillDir\SKILL.md" -Force
        }
        if (Test-Path "$TempDir\santi\references") {
            Copy-Item "$TempDir\santi\references\*.md" -Destination "$SkillDir\references\" -Force
        }

        # Copy sub-skills
        if (Test-Path "$TempDir\santi\skills") {
            Write-Host "Installing sub-skills..."
            Get-ChildItem "$TempDir\santi\skills" -Directory | ForEach-Object {
                $TargetDir = Join-Path $env:USERPROFILE ".claude\skills\$($_.Name)"
                New-Item -ItemType Directory -Path $TargetDir -Force | Out-Null
                if (Test-Path (Join-Path $_.FullName "SKILL.md")) {
                    Copy-Item (Join-Path $_.FullName "SKILL.md") -Destination "$TargetDir\SKILL.md" -Force
                }

                # Copy assets if they exist
                $AssetsDir = Join-Path $_.FullName "assets"
                if (Test-Path $AssetsDir) {
                    $TargetAssets = Join-Path $TargetDir "assets"
                    New-Item -ItemType Directory -Path $TargetAssets -Force | Out-Null
                    Copy-Item "$AssetsDir\*.md" -Destination "$TargetAssets\" -Force
                }
            }
        }

        # Copy agents
        if (Test-Path "$TempDir\santi\agents") {
            Write-Host "Installing subagents..."
            Copy-Item "$TempDir\santi\agents\*.md" -Destination "$AgentDir\" -Force
        }

        # Copy scripts (optional Python tools)
        $ScriptsSource = "$TempDir\santi\scripts"
        if (Test-Path $ScriptsSource) {
            Write-Host "Installing Python scripts..."
            $ScriptsDir = Join-Path $SkillDir "scripts"
            New-Item -ItemType Directory -Path $ScriptsDir -Force | Out-Null
            Copy-Item "$ScriptsSource\*.py" -Destination "$ScriptsDir\" -Force
            if (Test-Path "$TempDir\santi\requirements.txt") {
                Copy-Item "$TempDir\santi\requirements.txt" -Destination "$SkillDir\requirements.txt" -Force
            }
        }

        Write-Host ""
        Write-Host "Santi installed successfully!" -ForegroundColor Green
        Write-Host ""
        Write-Host "Usage:"
        Write-Host " 1. Start Claude Code: claude"
        Write-Host " 2. Use the installed skills and agents"
    }
    finally {
        # Cleanup temp directory
        if (Test-Path $TempDir) {
            Remove-Item -Path $TempDir -Recurse -Force -ErrorAction SilentlyContinue
        }
    }
}

Main
