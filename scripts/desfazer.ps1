# Desfaz o conectar-muse.ps1: tira a chave do Muse, fecha a porta e desliga o servidor SSH.
# Rode no PowerShell COMO ADMINISTRADOR:  powershell -ExecutionPolicy Bypass -File .\scripts\desfazer.ps1
$ErrorActionPreference = 'Stop'
$MARCA = 'muse-conectar'
$eu = [Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()
if (-not $eu.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
  throw 'Abra o PowerShell como Administrador e rode de novo.'
}

# remove só as linhas que o conectar-muse.ps1 gravou (as outras chaves ficam)
foreach ($arq in @('C:\ProgramData\ssh\administrators_authorized_keys', (Join-Path $env:USERPROFILE '.ssh\authorized_keys'))) {
  if (Test-Path $arq) {
    $resto = @(Get-Content $arq | Where-Object { $_ -notmatch "\s$MARCA$" })
    Set-Content -Path $arq -Value $resto -Encoding ascii
    Write-Host "chave do Muse removida de $arq"
  }
}

Get-NetFirewallRule -Name 'sshd-tailscale-muse' -ErrorAction SilentlyContinue | Remove-NetFirewallRule
$cfg = 'C:\ProgramData\ssh\sshd_config'
if (Test-Path $cfg) {
  $txt = (Get-Content $cfg -Raw) -replace '(?s)# --- muse \(gerenciado\) ---.*?# --- fim muse ---\r?\n?', ''
  Set-Content $cfg -Value $txt -Encoding ascii
}
if (Get-Service sshd -ErrorAction SilentlyContinue) {
  Stop-Service sshd
  Set-Service sshd -StartupType Disabled
}
Write-Host 'Pronto: o Muse não entra mais neste PC. (O OpenSSH continua instalado, desligado.)'
