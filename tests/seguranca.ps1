$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot '..\scripts\muse-comum.ps1')

function Assert-Equal($Actual, $Expected) {
  if ($Actual -cne $Expected) { throw 'Resultado inesperado.' }
}
function Assert-Throws([scriptblock]$Run) {
  try { & $Run | Out-Null } catch { return }
  throw 'Era esperado um erro.'
}
$bytes = [byte[]](@(0,0,0,11,115,115,104,45,101,100,50,53,53,49,57,0,0,0,32) + (1..32))
$blob = [Convert]::ToBase64String($bytes)
$pub = "ssh-ed25519 $blob exemplo"
$line = New-MuseKeyLine $pub '100.100.2.3'
Assert-Equal $line ('restrict,pty,from="100.100.2.3" ssh-ed25519 ' + $blob + ' conectar-muse-v2')
foreach ($peer in @('192.168.1.4','100.128.0.1','100.100.2.3/32','100.100.2.3,100.100.2.4','100.100.02.3')) {
  Assert-Throws { New-MuseKeyLine $pub $peer }
}
Assert-Throws { New-MuseKeyLine ($pub + [char]10 + $pub) '100.100.2.3' }
Assert-Throws { New-MuseKeyLine ('ssh-ed25519 ' + ('A' * 68)) '100.100.2.3' }

$existing = 'ssh-rsa OTHER keep' + [char]13 + [char]10 + '# keep this line too' + [char]10
$installed = Update-MuseKeyText $existing $line
Assert-Equal $installed ($existing + $line + [Environment]::NewLine)
Assert-Equal (Update-MuseKeyText $installed $line) $installed
Assert-Throws { Update-MuseKeyText $installed (New-MuseKeyLine $pub '100.100.2.4') }
Assert-Equal (Update-MuseKeyText $installed -Remove) $existing
Assert-Equal (Update-MuseKeyText $existing -Remove) $existing
Assert-Equal (Update-MuseKeyText ($existing + $line) -Remove) $existing
Assert-Equal (Update-MuseKeyText (Update-MuseKeyText '' $line) -Remove) ''
Assert-Throws { Update-MuseKeyText ($pub + [char]10) $line }
Assert-Throws { Update-MuseKeyText 'unterminated' $line }

foreach ($name in @('conectar-muse.ps1','desfazer.ps1','muse-comum.ps1')) {
  $path = Join-Path $PSScriptRoot ('..\scripts\' + $name)
  $tokens = $null
  $errors = $null
  $null = [System.Management.Automation.Language.Parser]::ParseFile($path, [ref]$tokens, [ref]$errors)
  if ($errors.Count) { throw ($errors | Out-String) }
}
Write-Host 'Chave, origem, idempotencia, reversao e sintaxe: OK.'
