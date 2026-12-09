# Windows PowerShell 5.1, 64-bit, SEM elevar, na mesma conta local muse-ssh.
. (Join-Path $PSScriptRoot 'muse-comum.ps1')
if (Set-MuseKey -Remove) {
  Write-Host 'Chave do Muse removida. Encerre sessoes do Muse que ja estejam abertas.'
} else {
  Write-Host 'Nenhuma chave gerenciada foi encontrada nesta conta.'
}
Write-Host 'O servico SSH, a configuracao e o firewall nao foram alterados.'
