function t($n, [scriptblock]$b) { $s = [Diagnostics.Stopwatch]::StartNew(); 1..20 | % { & $b *> $null }; '{0,-34} {1,5:n0} ms each' -f $n, ($s.ElapsedMilliseconds / 20) }
t 'PowerShell: start a Windows program' { rg --version }
t 'PowerShell: git status' { git status }
t 'PowerShell: starship prompt' { starship prompt }
"git -> $((Get-Command git).Source)"
