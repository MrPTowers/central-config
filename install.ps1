# Windows bootstrap: installs tools with winget and links the configs in this repo.
#
#   powershell -ExecutionPolicy Bypass -File .\install.ps1              install packages, then link
#   powershell -ExecutionPolicy Bypass -File .\install.ps1 -LinksOnly   only link (what sync.ps1 runs)
#
# Symbolic links need Developer Mode (Settings > System > For developers) or an
# admin shell. Without either, folders fall back to junctions and files to hard
# links; sync.ps1 re-creates those after every pull.
param(
    [switch]$LinksOnly,
    # Testing only: put every target under this folder instead of your real profile.
    [string]$Root
)
$ErrorActionPreference = 'Stop'

$Repo = $PSScriptRoot
$Stamp = Get-Date -Format 'yyyyMMdd-HHmmss'

# Packages installed with winget. Edit this list to add tools.
# ripgrep/fd: Telescope search. Node.js: language servers Mason installs.
# GitHub CLI: adding SSH keys to GitHub.
$Packages = @('Git.Git', 'Neovim.Neovim', 'BurntSushi.ripgrep.MSVC', 'sharkdp.fd',
              'OpenJS.NodeJS.LTS', 'GitHub.cli')

$HomeDir = $HOME
$LocalAppData = $env:LOCALAPPDATA
$Docs = [Environment]::GetFolderPath('MyDocuments')
if ($Root) {
    $HomeDir = Join-Path $Root 'home'
    $LocalAppData = Join-Path $Root 'localappdata'
    $Docs = Join-Path $Root 'documents'
}

# repo path -> target path
$Links = @(
    @('nvim',                   (Join-Path $LocalAppData 'nvim')),
    @('git\gitconfig',          (Join-Path $HomeDir '.gitconfig')),
    @('git\ignore',             (Join-Path $HomeDir '.config\git\ignore')),
    @('powershell\profile.ps1', (Join-Path $Docs 'WindowsPowerShell\Microsoft.PowerShell_profile.ps1')),
    @('powershell\profile.ps1', (Join-Path $Docs 'PowerShell\Microsoft.PowerShell_profile.ps1')),
    @('ssh\config',             (Join-Path $HomeDir '.ssh\config')),
    @('claude\CLAUDE.md',       (Join-Path $HomeDir '.claude\CLAUDE.md')),
    @('claude\settings.json',   (Join-Path $HomeDir '.claude\settings.json'))
)

function Install-Packages {
    if (-not (Get-Command winget -ErrorAction SilentlyContinue)) {
        Write-Host "winget not found; install these yourself: $($Packages -join ', ')"
        return
    }
    foreach ($id in $Packages) {
        Write-Host "==> winget install $id"
        winget install --id $id -e --accept-package-agreements --accept-source-agreements --silent
    }
}

# Keep user.email (and anything else private) out of the repo.
function Write-LocalGitConfig {
    $local = Join-Path $HomeDir '.gitconfig.local'
    if (Test-Path $local) { return }
    $current = Join-Path $HomeDir '.gitconfig'
    $email = ''
    $item = Get-Item $current -ErrorAction SilentlyContinue
    if ($item -and -not $item.LinkType -and (Get-Command git -ErrorAction SilentlyContinue)) {
        $email = (git config --file $current user.email) 2>$null
    }
    if (-not $email) { $email = Read-Host 'Git email for commits (blank to skip)' }
    if ($email) {
        New-Item -ItemType Directory -Force (Split-Path $local) | Out-Null
        Set-Content -Path $local -Value "[user]`n`temail = $email" -Encoding ascii
        Write-Host "    wrote $local"
    }
}

# Hosts stay private: an existing ~/.ssh/config becomes ~/.ssh/config.local,
# which the shared config includes.
function Initialize-SshConfig {
    $sshDir = Join-Path $HomeDir '.ssh'
    New-Item -ItemType Directory -Force $sshDir | Out-Null
    $cfg = Join-Path $sshDir 'config'
    $local = Join-Path $sshDir 'config.local'
    $item = Get-Item $cfg -Force -ErrorAction SilentlyContinue
    if ($item -and -not $item.LinkType -and -not (Test-Path $local)) {
        Move-Item $cfg $local
        Write-Host "    moved   $cfg -> $local (your hosts stay out of the repo)"
    }
}

# New machine: create a key and offer to add it to GitHub.
function New-SshKey {
    $key = Join-Path $HomeDir '.ssh\id_ed25519'
    if (Test-Path $key) { return }
    if (-not (Get-Command ssh-keygen -ErrorAction SilentlyContinue)) {
        Write-Host 'ssh-keygen not found. Add the OpenSSH Client in Settings > System > Optional features.'
        return
    }
    Write-Host "==> No SSH key found. Creating $key (choose a passphrase)."
    ssh-keygen -t ed25519 -C "$env:USERNAME@$env:COMPUTERNAME" -f $key
    Write-Host 'Public key:'
    Get-Content "$key.pub"
    if (Get-Command gh -ErrorAction SilentlyContinue) {
        gh auth status *> $null
        if ($LASTEXITCODE -eq 0) {
            $answer = Read-Host 'Add this key to your GitHub account with gh? [y/N]'
            if ($answer -match '^[yY]') {
                gh ssh-key add "$key.pub" --title $env:COMPUTERNAME
                return
            }
        }
    }
    Write-Host 'To use it with GitHub, add it at https://github.com/settings/ssh/new'
}

function New-ConfigLink([string]$Rel, [string]$Dst) {
    $src = Join-Path $Repo $Rel
    $isDir = Test-Path $src -PathType Container
    New-Item -ItemType Directory -Force (Split-Path $Dst) | Out-Null

    $existing = Get-Item $Dst -Force -ErrorAction SilentlyContinue
    if ($existing) {
        $target = @($existing.Target) | Select-Object -First 1
        if ($existing.LinkType -in 'SymbolicLink', 'Junction' -and $target -and
            [IO.Path]::GetFullPath($target).TrimEnd('\') -eq [IO.Path]::GetFullPath($src).TrimEnd('\')) {
            Write-Host "    ok      $Dst"
            return
        }
        if ($existing.LinkType -eq 'HardLink') {
            # A hard link from an earlier run: its content may be stale after a pull.
            Remove-Item $Dst -Force
        } elseif ($existing.LinkType) {
            # A link to somewhere else: remove the link only, never its target.
            $existing.Delete()
        } else {
            Move-Item $Dst "$Dst.bak-$Stamp"
            Write-Host "    backup  $Dst -> $Dst.bak-$Stamp"
        }
    }

    try {
        New-Item -ItemType SymbolicLink -Path $Dst -Target $src -ErrorAction Stop | Out-Null
        Write-Host "    linked  $Dst"
    } catch {
        if ($isDir) {
            New-Item -ItemType Junction -Path $Dst -Target $src | Out-Null
            Write-Host "    junction $Dst"
        } else {
            New-Item -ItemType HardLink -Path $Dst -Target $src | Out-Null
            Write-Host "    hardlink $Dst (turn on Developer Mode for real symlinks)"
        }
    }
}

if (-not $LinksOnly) { Install-Packages }
Write-LocalGitConfig
Initialize-SshConfig
Write-Host '==> Linking configs'
foreach ($pair in $Links) { New-ConfigLink $pair[0] $pair[1] }
if (-not $LinksOnly) { New-SshKey }

if (-not $Root) {
    $policy = Get-ExecutionPolicy -Scope CurrentUser
    if ($policy -in 'Undefined', 'Restricted' -and (Get-ExecutionPolicy) -in 'Restricted', 'AllSigned') {
        Write-Host ''
        Write-Host 'Your execution policy blocks profile scripts, so the prompt will not load.'
        Write-Host 'To allow local scripts, run:  Set-ExecutionPolicy -Scope CurrentUser RemoteSigned'
    }
}
Write-Host 'Done. Open a new terminal to pick up the changes.'
