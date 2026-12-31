# Sets up a Windows machine. Run it through setup.cmd.
# Works with the Windows PowerShell 5.1 that every PC ships with.
param(
    [ValidateSet('apply', 'preview', 'undo', 'update')]
    [string]$Command = 'apply',
    [switch]$Yes
)
$ErrorActionPreference = 'Stop'

$Repo = $PSScriptRoot
$State = "$HOME\.local\state\dev-setup"
$Config = "$HOME\.config\dev-setup"
# Documents can live in OneDrive, so ask Windows where it is.
$ProfileFile = Join-Path ([Environment]::GetFolderPath('MyDocuments')) 'PowerShell\profile.ps1'
$ProfileLine = '. "$HOME\.config\dev-setup\shell.ps1" # dev-setup'

function Stop-Setup($text) {
    Write-Host "dev-setup: $text" -ForegroundColor Red
    exit 1
}

function Confirm-Step($question) {
    if ($Yes) { return }
    if ((Read-Host "$question [y/N]") -notin 'y', 'yes') {
        Write-Host 'Nothing was changed.'
        exit 0
    }
}

# mise does the work. Reading its settings from this repo keeps your own mise
# settings out of the run.
function Get-Mise {
    $pins = @{}
    foreach ($line in Get-Content "$Repo\machines\mise-version.txt") {
        if ($line -notmatch '^#') { $key, $value = $line -split ' '; $pins[$key] = $value }
    }
    $arch = if ($env:PROCESSOR_ARCHITECTURE -eq 'ARM64') { 'arm64' } else { 'x64' }
    $version = $pins['version']
    $script:Mise = "$HOME\.cache\dev-setup\mise-$version\mise.exe"
    if (Test-Path $Mise) { return }
    Write-Host "Downloading mise $version, the tool that does the setup..."
    New-Item -ItemType Directory -Force (Split-Path $Mise) | Out-Null
    [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
    $ProgressPreference = 'SilentlyContinue'
    Invoke-WebRequest -UseBasicParsing -OutFile "$Mise.download" `
        "https://github.com/jdx/mise/releases/download/v$version/mise-v$version-windows-$arch.exe"
    if ((Get-FileHash "$Mise.download" -Algorithm SHA256).Hash -ne $pins["windows-$arch"]) {
        Stop-Setup "the mise download doesn't match its checksum"
    }
    Move-Item "$Mise.download" $Mise
}

function Invoke-Mise {
    $before = $env:MISE_CONFIG_DIR, $env:MISE_ENV, $env:MISE_LOCKED
    $env:MISE_CONFIG_DIR = "$Repo\machines"
    $env:MISE_ENV = 'desktop-windows'
    $env:MISE_LOCKED = '1'
    Push-Location "$env:SystemDrive\"
    # Windows PowerShell treats a program's progress text as an error.
    $ErrorActionPreference = 'Continue'
    try { & $Mise @args } finally {
        Pop-Location
        $env:MISE_CONFIG_DIR, $env:MISE_ENV, $env:MISE_LOCKED = $before
    }
}

# Programs that winget has just installed are not on this window's Path yet.
function Update-Path {
    $env:Path = [Environment]::GetEnvironmentVariable('Path', 'Machine') + ';' +
        [Environment]::GetEnvironmentVariable('Path', 'User') + ";$env:Path"
}

if ($Command -eq 'undo') {
    if (-not (Test-Path "$State\checkpoint")) { Stop-Setup 'there is nothing to undo on this machine' }
    Get-Mise
    $number = Get-Content "$State\checkpoint"
    Write-Host 'These settings files go back to how they were before the first setup:'
    Invoke-Mise dot rollback --to $number --all --dry-run
    Confirm-Step 'Undo the setup?'
    Invoke-Mise exec '--' zellij setup --uninstall-desktop-entry | Out-Null
    Invoke-Mise dot rollback --to $number --all --yes
    if ($LASTEXITCODE -ne 0) { Stop-Setup 'a file could not be put back, see above' }
    if (Test-Path $ProfileFile) {
        $rest = @(Get-Content $ProfileFile | Where-Object { $_ -ne $ProfileLine })
        if ($rest.Count) { Set-Content $ProfileFile $rest } else { Remove-Item $ProfileFile }
    }
    Remove-Item "$State\checkpoint"
    Write-Host 'Done. Open a new terminal. The installed apps and tools are still there.'
    exit 0
}

if ($Command -eq 'update') {
    git -C $Repo pull --ff-only
    if ($LASTEXITCODE -ne 0) { Stop-Setup 'could not get the newest version, see above' }
    & "$Repo\setup.ps1" -Yes:$Yes
    exit $LASTEXITCODE
}

if (-not (Get-Command winget -ErrorAction SilentlyContinue)) {
    Stop-Setup 'winget is missing. Install "App Installer" from the Microsoft Store first.'
}
# The first use of winget on a PC asks you to accept the Microsoft Store's terms.
# That answer is yours, so let winget ask here, before mise uses it.
winget list --id Git.Git --exact
if ($LASTEXITCODE -ne 0) { Stop-Setup 'winget is not ready, see above' }
Get-Mise
Write-Host 'The plan:'
Invoke-Mise bootstrap --dry-run
if ($LASTEXITCODE -ne 0) { Stop-Setup 'the plan could not be made, see above' }
Write-Host "add one line to $ProfileFile"
if ($Command -eq 'preview') {
    Write-Host 'This was a preview. Nothing was changed.'
    exit 0
}
Confirm-Step 'Set up this machine?'

New-Item -ItemType Directory -Force $State, $Config, "$HOME\.local\bin" | Out-Null
if (-not (Test-Path "$State\checkpoint")) {
    # Save every settings file as it is now, so undo can bring it back.
    $saved = Invoke-Mise dot save --description 'before dev-setup' 2>&1 | Out-String
    if ($saved -notmatch 'checkpoint (\d+)') { Stop-Setup "couldn't save your current settings: $saved" }
    Set-Content "$State\checkpoint" $Matches[1]
}

Copy-Item $Mise "$HOME\.local\bin\mise.exe" -Force
Invoke-Mise bootstrap --yes
if ($LASTEXITCODE -ne 0) {
    Stop-Setup 'a step failed, see above. Run setup.cmd again to continue, or setup.cmd undo to go back.'
}
Update-Path

if (-not (Test-Path $ProfileFile) -or (Get-Content $ProfileFile) -notcontains $ProfileLine) {
    New-Item -ItemType Directory -Force (Split-Path $ProfileFile) | Out-Null
    Add-Content $ProfileFile $ProfileLine
}

$origin = git -C $Repo remote get-url origin
if (-not $origin) { $origin = $Repo }
Set-Content "$Config\source" $origin

# Your name and email stay in your own .gitconfig, never in this repo.
if (-not $Yes) {
    foreach ($key in 'user.name', 'user.email') {
        if (-not (git config --global $key)) {
            $value = Read-Host "Git $key for your commits (Enter to skip)"
            if ($value) { git config --global $key $value }
        }
    }
}

Invoke-Mise exec '--' zellij setup --install-desktop-entry
if ($LASTEXITCODE -ne 0) { Write-Host "Couldn't add Zellij to your apps. Start it with: zellij terminal" }
if (Get-Command code -ErrorAction SilentlyContinue) {
    foreach ($extension in Get-Content "$Repo\editor\extensions.txt") {
        code --install-extension $extension | Out-Null
        if ($LASTEXITCODE -ne 0) { Write-Host "Couldn't install the editor extension $extension" }
    }
}

Write-Host ''
Write-Host 'Done. Open Zellij from the Start menu, or open PowerShell 7.'
Write-Host 'Sign in to GitHub once with: gh auth login'
