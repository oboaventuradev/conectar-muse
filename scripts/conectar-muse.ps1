# Windows PowerShell 5.1, 64-bit, SEM elevar, na conta local muse-ssh.
param(
  [Parameter(Mandatory = $true)][string]$ChavePublica,
  [Parameter(Mandatory = $true)][string]$IpMuse
)
. (Join-Path $PSScriptRoot 'muse-comum.ps1')
$line = New-MuseKeyLine -PublicKey $ChavePublica -Peer $IpMuse
if ((Get-Service -Name sshd -ErrorAction SilentlyContinue).Status -ne 'Running') {
  throw 'O OpenSSH precisa estar ativo e configurado antes. Veja o README.'
}
if (Set-MuseKey -Line $line) {
  Write-Host 'Chave instalada no perfil da conta muse-ssh.'
} else {
  Write-Host 'A mesma chave ja estava instalada.'
}
Write-Host 'Use muse-ssh e o IPv4 Tailscale do PC. Teste com hostname a partir do Muse.'
