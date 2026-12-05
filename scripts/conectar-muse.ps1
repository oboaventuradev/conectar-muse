# Conecta o Muse (agente de IA da Meta) ao seu PC Windows por SSH, só pela sua rede Tailscale.
# Testado no Windows 11 em português. Rode no PowerShell COMO ADMINISTRADOR:
#   powershell -ExecutionPolicy Bypass -File .\scripts\conectar-muse.ps1 -ChavePublica "ssh-ed25519 AAAA... "
# A chave pública é a linha que o Muse te passa (começa com ssh-ed25519). Chave pública não é segredo.
# Para desfazer tudo: .\scripts\desfazer.ps1
param(
  [Parameter(Mandatory = $true)][string]$ChavePublica
)
$ErrorActionPreference = 'Stop'
$MARCA = 'muse-conectar'   # vai no fim da linha da chave, para o desfazer.ps1 achar e remover só ela

# 0) Administrador? (o enum funciona em qualquer idioma; o texto 'Administrator' não funciona no Windows em português)
$eu = [Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()
if (-not $eu.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
  throw 'Abra o PowerShell como Administrador (botão direito > Executar como administrador) e rode de novo.'
}

# 1) Chave: aceita só uma linha de chave pública, e troca o comentário pela marca
$partes = ($ChavePublica.Trim() -split '\s+')
if ($partes.Count -lt 2 -or $partes[0] -notmatch '^(ssh-ed25519|ssh-rsa|ecdsa-sha2-nistp(256|384|521))$' -or $partes[1] -notmatch '^[A-Za-z0-9+/=]{40,}$') {
  throw 'Isso não parece uma chave pública SSH. Peça ao Muse a linha que começa com ssh-ed25519.'
}
$linha = "$($partes[0]) $($partes[1]) $MARCA"

# 2) Tailscale instalado e logado?
$ts = Get-Command tailscale -ErrorAction SilentlyContinue
if (-not $ts) { throw 'Instale o Tailscale (https://tailscale.com/download) e entre na sua conta antes de continuar.' }
$ip = (& tailscale ip -4 2>$null | Select-Object -First 1)
if (-not $ip) { throw 'O Tailscale está instalado, mas não conectado. Abra o Tailscale e entre na sua conta.' }

# 3) Servidor OpenSSH
if ((Get-WindowsCapability -Online -Name 'OpenSSH.Server*').State -ne 'Installed') {
  Write-Host '... instalando o OpenSSH Server (pode levar alguns minutos)'
  Add-WindowsCapability -Online -Name 'OpenSSH.Server~~~~0.0.1.0' | Out-Null
}
Start-Service sshd; Stop-Service sshd   # a primeira partida cria C:\ProgramData\ssh\sshd_config

# 4) Grava a chave nos DOIS lugares que o OpenSSH do Windows pode ler:
#    - usuário administrador: C:\ProgramData\ssh\administrators_authorized_keys
#    - usuário comum (e garantia, porque o "Match Group administrators" do sshd_config não casa no Windows em português)
function Add-Chave([string]$arquivo) {
  $existentes = if (Test-Path $arquivo) { @(Get-Content $arquivo) } else { @() }
  $resto = $existentes | Where-Object { $_ -notmatch [regex]::Escape($partes[1]) }
  Set-Content -Path $arquivo -Value (@($resto) + $linha) -Encoding ascii
}
$adm = 'C:\ProgramData\ssh\administrators_authorized_keys'
Add-Chave $adm
# Permissões por SID (nomes como "Administrators" falham no Windows em português): só Administradores e SYSTEM
icacls $adm /inheritance:r /grant:r '*S-1-5-32-544:F' /grant:r '*S-1-5-18:F' | Out-Null
if ($LASTEXITCODE -ne 0) { throw 'Não consegui ajustar as permissões de administrators_authorized_keys.' }

$pasta = Join-Path $env:USERPROFILE '.ssh'
New-Item -ItemType Directory -Force -Path $pasta | Out-Null
$usr = Join-Path $pasta 'authorized_keys'
Add-Chave $usr
$sid = [Security.Principal.WindowsIdentity]::GetCurrent().User.Value
icacls $pasta /inheritance:r /grant:r "*${sid}:(OI)(CI)F" /grant:r '*S-1-5-18:(OI)(CI)F' | Out-Null
if ($LASTEXITCODE -ne 0) { throw 'Não consegui ajustar as permissões da pasta .ssh.' }
icacls $usr /inheritance:r /grant:r "*${sid}:F" /grant:r '*S-1-5-18:F' | Out-Null
if ($LASTEXITCODE -ne 0) { throw 'Não consegui ajustar as permissões de authorized_keys.' }

# 5) sshd_config: só chave, nunca senha (bloco marcado, refeito a cada execução; cópia em sshd_config.bak)
$cfg = 'C:\ProgramData\ssh\sshd_config'
Copy-Item $cfg "$cfg.bak" -Force
$txt = (Get-Content $cfg -Raw) -replace '(?s)# --- muse \(gerenciado\) ---.*?# --- fim muse ---\r?\n?', ''
$bloco = "# --- muse (gerenciado) ---`r`nPubkeyAuthentication yes`r`nPasswordAuthentication no`r`n# --- fim muse ---`r`n"
Set-Content $cfg -Value ($bloco + $txt) -Encoding ascii

# 6) Firewall: porta 22 só para a faixa do Tailscale (100.64.0.0/10). Nada da rede local nem da internet.
Get-NetFirewallRule -Name 'OpenSSH-Server-In-TCP' -ErrorAction SilentlyContinue | Disable-NetFirewallRule
Get-NetFirewallRule -Name 'sshd-tailscale-muse' -ErrorAction SilentlyContinue | Remove-NetFirewallRule
New-NetFirewallRule -Name 'sshd-tailscale-muse' -DisplayName 'SSH Tailscale (Muse)' -Direction Inbound -Protocol TCP -LocalPort 22 -RemoteAddress '100.64.0.0/10' -Action Allow | Out-Null

# 7) Serviço ligado e automático
Set-Service sshd -StartupType Automatic
Restart-Service sshd
$ok = (Test-NetConnection -ComputerName localhost -Port 22 -WarningAction SilentlyContinue).TcpTestSucceeded
if (-not $ok) { throw 'O sshd não abriu a porta 22. Veja C:\ProgramData\ssh\logs\sshd.log' }

$usuario = $env:USERNAME
Write-Host ''
Write-Host '============================================================'
Write-Host ' PRONTO. Mande isto para o Muse:'
Write-Host '============================================================'
Write-Host " Pode entrar no meu PC por SSH: usuario $usuario, endereco Tailscale $ip."
Write-Host ' Use a sua chave e rode "hostname" para testar.'
Write-Host '============================================================'
Write-Host ' Se ele disser "Permission denied (publickey)":'
Write-Host '   Get-Content C:\ProgramData\ssh\logs\sshd.log -Tail 20'
Write-Host ' Para desfazer tudo: .\scripts\desfazer.ps1'
