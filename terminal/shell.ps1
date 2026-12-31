# Shared PowerShell 7 setup. Replaced on every run of setup.cmd, so don't edit this copy.
# Your own lines go in ~/.config/dev-setup/local.ps1, which is read last.

$env:Path = "$HOME\.local\bin;$env:Path"
if (Get-Command mise -ErrorAction SilentlyContinue) {
    (&mise activate pwsh) | Out-String | Invoke-Expression
}

# History search, suggestions and tab menu, the same keys as in zsh.
# Needs a real terminal, so skip it when a script loads the profile.
if (-not [Console]::IsOutputRedirected -and (Get-Module -ListAvailable PSReadLine)) {
    Set-PSReadLineOption -EditMode Emacs -PredictionSource History -HistoryNoDuplicates -BellStyle None
    Set-PSReadLineOption -AddToHistoryHandler { param($line) -not $line.StartsWith(' ') }
    Set-PSReadLineKeyHandler -Key UpArrow -Function HistorySearchBackward
    Set-PSReadLineKeyHandler -Key DownArrow -Function HistorySearchForward
    Set-PSReadLineKeyHandler -Key Tab -Function MenuComplete

    # Ctrl+R searches history, Ctrl+T finds files.
    if (Get-Command fzf -ErrorAction SilentlyContinue) {
        Set-PSReadLineKeyHandler -Key Ctrl+r -ScriptBlock {
            $lines = [IO.File]::ReadAllLines((Get-PSReadLineOption).HistorySavePath)
            [array]::Reverse($lines)
            $pick = $lines | Select-Object -Unique | fzf --height 40% --layout reverse
            [Microsoft.PowerShell.PSConsoleReadLine]::InvokePrompt()
            if ($pick) {
                [Microsoft.PowerShell.PSConsoleReadLine]::RevertLine()
                [Microsoft.PowerShell.PSConsoleReadLine]::Insert($pick)
            }
        }
        Set-PSReadLineKeyHandler -Key Ctrl+t -ScriptBlock {
            $pick = fzf --height 40% --layout reverse
            [Microsoft.PowerShell.PSConsoleReadLine]::InvokePrompt()
            if ($pick) { [Microsoft.PowerShell.PSConsoleReadLine]::Insert("'$pick'") }
        }
    }
}

# Aliases. Keep this list the same as the one in shell.zsh.
# PowerShell has built-in aliases named gc, gl and gp, which must go first.
foreach ($name in 'gc', 'gl', 'gp') { Remove-Item "Alias:$name" -Force -ErrorAction SilentlyContinue }
function ll { Get-ChildItem @args }
function la { Get-ChildItem -Force @args }
function gs { git status --short --branch @args }
function ga { git add @args }
function gc { git commit @args }
function gd { git diff @args }
function gl { git log --oneline --graph -20 @args }
function gp { git push @args }
function gu { git pull @args }
function mkcd($dir) { New-Item -ItemType Directory -Force $dir | Out-Null; Set-Location $dir }

# new-project <folder>: start a project from the shared starter.
function new-project($dir) {
    if (-not $dir) { Write-Output 'usage: new-project <folder>'; return }
    copier copy (Get-Content "$HOME/.config/dev-setup/source") $dir
    if ($LASTEXITCODE -ne 0) { return }
    Set-Location $dir
    if (-not (Test-Path .git)) { git init -q }
    prek install
}

$env:STARSHIP_CONFIG = "$HOME/.config/dev-setup/starship.toml"
if (Get-Command starship -ErrorAction SilentlyContinue) {
    Invoke-Expression (&starship init powershell | Out-String)
}

if (Test-Path "$HOME/.config/dev-setup/local.ps1") { . "$HOME/.config/dev-setup/local.ps1" }
