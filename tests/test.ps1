# Runs the whole setup on this Windows machine: first run, second run, undo.
# Meant for a throwaway machine such as a CI runner. It changes real settings.
if ($env:CI -ne 'true') { throw 'only run this on a throwaway machine, with CI=true' }
$Repo = Split-Path $PSScriptRoot
$script:Failed = 0
$ProfileFile = Join-Path ([Environment]::GetFolderPath('MyDocuments')) 'PowerShell\profile.ps1'

function Test-That($name, [scriptblock]$test) {
    $problem = $null
    try { $out = & $test 2>&1 | Out-String; $good = $LASTEXITCODE -eq 0 } catch { $good = $false; $problem = $_ }
    if ($good) { Write-Host "ok    $name" } else { Write-Host "FAIL  $name`n$out$problem"; $script:Failed = 1 }
    $global:LASTEXITCODE = 0
}
function Get-Settings {
    $files = "$HOME\.gitconfig", "$HOME\.config\git\ignore", "$env:APPDATA\Zellij\config\config.kdl",
        "$env:APPDATA\Code\User\settings.json", $ProfileFile
    ($files | ForEach-Object { if (Test-Path $_) { "$_ $((Get-FileHash $_).Hash)" } else { "$_ missing" } }) -join "`n"
}
# A new terminal: the Path as Windows stores it, and the profile loaded.
function Invoke-NewShell($code) {
    $path = $env:Path
    $env:Path = [Environment]::GetEnvironmentVariable('Path', 'Machine') + ';' + [Environment]::GetEnvironmentVariable('Path', 'User')
    try { pwsh -Command "`$ErrorActionPreference='Stop'; $code; exit 0" } finally { $env:Path = $path }
}
function Assert-Same($got, $want) { if ($got -ne $want) { throw "expected:`n$want`ngot:`n$got" } ; $global:LASTEXITCODE = 0 }

git config --global user.name 'Test Person'
git config --global pull.ff true
$before = Get-Settings

& "$Repo\setup.cmd" preview
Test-That 'preview works' { if ($LASTEXITCODE) { throw $LASTEXITCODE } }
Test-That 'preview changes nothing' { Assert-Same (Get-Settings) $before }

& "$Repo\setup.cmd" -Yes
if ($LASTEXITCODE) { Write-Host 'FAIL  first run'; exit 1 }

Test-That 'tools work in a new PowerShell' {
    Invoke-NewShell 'foreach ($t in "mise","starship","zellij","fzf","rg","fd","jq","gh","uv","copier","prek","betterleaks","node","python","cargo") { & $t --version | Out-Null; if ($LASTEXITCODE) { throw $t } }'
}
Test-That 'tools come from this setup' { Invoke-NewShell 'if ((node --version) -notlike "v26*") { throw (Get-Command node).Source }' }
Test-That 'aliases work' { Invoke-NewShell 'if ((Get-Command gl).Definition -notmatch "--graph") { throw "gl" }; gs | Out-Null' }
Test-That 'prompt shows the folder' { Invoke-NewShell 'cd C:\Windows; if ((prompt | Out-String) -notmatch "Windows") { throw (prompt) }' }
Test-That 'Zellij accepts its settings' { Invoke-NewShell '$o = zellij setup --check | Out-String; $o; if ($o -notmatch "Well defined") { throw $o }' }
Test-That 'your own Git settings win' { Assert-Same (git config --global --includes pull.ff) 'true' }
Test-That 'shared Git settings apply' { Assert-Same (git config --global --includes fetch.prune) 'true' }

$after = Get-Settings
& "$Repo\setup.cmd" -Yes | Out-Null
Test-That 'a second run changes nothing' { Assert-Same (Get-Settings) $after }

Test-That 'a new project passes its own checks' {
    Invoke-NewShell "copier copy --defaults --vcs-ref HEAD '$Repo' C:\dev-setup-project; cd C:\dev-setup-project; git init -q; git add .; mise trust -q; mise install -q; mise run check; if (`$LASTEXITCODE) { throw 'check' }"
}

& "$Repo\setup.cmd" undo -Yes
Test-That 'undo puts every settings file back' { Assert-Same (Get-Settings) $before }
exit $script:Failed
