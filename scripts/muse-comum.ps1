# Funcoes compartilhadas. Nenhuma delas muda o servico SSH.
$ErrorActionPreference = 'Stop'
$MarcaMuse = 'conectar-muse-v2'

function New-MuseKeyLine {
  param([string]$PublicKey, [string]$Peer)
  $ip = $null
  if (-not [Net.IPAddress]::TryParse($Peer, [ref]$ip) -or
      $ip.AddressFamily -ne [Net.Sockets.AddressFamily]::InterNetwork -or
      $ip.ToString() -cne $Peer) {
    throw 'Informe o IPv4 Tailscale exato do Muse, sem mascara nem lista.'
  }
  $octets = $ip.GetAddressBytes()
  if ($octets[0] -ne 100 -or $octets[1] -lt 64 -or $octets[1] -gt 127) {
    throw 'O IP informado nao esta na faixa IPv4 do Tailscale.'
  }
  if ($PublicKey -match '[\x00-\x1f\x7f]' -or
      $PublicKey.Trim() -cnotmatch '^ssh-ed25519 +([A-Za-z0-9+/]{68})(?: +[^\r\n]+)?$') {
    throw 'Cole uma unica linha de chave publica ssh-ed25519, sem quebra de linha.'
  }
  $token = $Matches[1]
  $key = [Convert]::FromBase64String($token)
  $prefix = [byte[]](0,0,0,11,115,115,104,45,101,100,50,53,53,49,57,0,0,0,32)
  if ($key.Length -ne 51 -or
      [Convert]::ToBase64String($key, 0, 19) -cne [Convert]::ToBase64String($prefix)) {
    throw 'A chave nao tem o formato OpenSSH Ed25519 esperado.'
  }
  'restrict,pty,from="{0}" ssh-ed25519 {1} {2}' -f $Peer, $token, $MarcaMuse
}

function Update-MuseKeyText {
  param([AllowEmptyString()][string]$Existing, [string]$Line, [switch]$Remove)
  # Nao altere entradas que nao sejam do formato escrito pelo instalador.
  $pattern = '(?m)^restrict,pty,from="[0-9.]+" ssh-ed25519 [A-Za-z0-9+/]{68} ' + $MarcaMuse + '(?:\r?\n|\z)'
  $entries = [regex]::Matches($Existing, $pattern)
  if ($Remove) { return [regex]::Replace($Existing, $pattern, '') }

  if ($Existing.Length -gt 0 -and -not $Existing.EndsWith([string][char]10)) {
    throw 'authorized_keys nao termina com quebra de linha. Corrija o arquivo antes de instalar.'
  }
  if ($entries.Count -eq 1 -and $entries[0].Value.TrimEnd() -ceq $Line) {
    return $Existing
  }
  if ($entries.Count -gt 0) { throw 'Ja existe uma chave gerenciada. Rode desfazer.ps1 para trocar.' }

  $keyBlob = ($Line -split ' ')[2]
  if ($Existing -cmatch ('(?:^|\s)' + [regex]::Escape($keyBlob) + '(?=\s|$)')) {
    throw 'Esta chave ja existe sem a marca deste instalador. Revise a entrada anterior antes de continuar.'
  }
  $Existing + $Line + [Environment]::NewLine
}

function Get-MuseAccount {
  # Rode SEM elevacao, no perfil dedicado; nao aceite admin nem com token filtrado pelo UAC.
  $identity = [Security.Principal.WindowsIdentity]::GetCurrent()
  $account = Get-LocalUser -Name 'muse-ssh' -ErrorAction SilentlyContinue
  if (-not $account -or -not $account.Enabled -or $account.SID.Value -ne $identity.User.Value) {
    throw 'Entre na conta local dedicada muse-ssh e abra o Windows PowerShell sem elevar.'
  }
  $adminGroup = [Security.Principal.SecurityIdentifier]'S-1-5-32-544'
  if (@(Get-LocalGroupMember -SID $adminGroup | Where-Object { $_.SID -eq $account.SID }).Count -gt 0 -or
      @($identity.Groups | Where-Object { $_.Value -eq $adminGroup.Value }).Count -gt 0) {
    throw 'A conta muse-ssh nao pode pertencer ao grupo Administradores.'
  }
  $identity.User
}

function Assert-MuseKeyPath {
  param([string]$Path, [Security.Principal.SecurityIdentifier]$Sid, [bool]$Directory)
  $item = Get-Item -LiteralPath $Path -Force
  if ($item.PSIsContainer -ne $Directory -or
      ($item.Attributes -band [IO.FileAttributes]::ReparsePoint)) {
    throw "Caminho inesperado ou redirecionado: $Path"
  }
  $acl = Get-Acl -LiteralPath $Path
  $sidType = [Security.Principal.SecurityIdentifier]
  $allowed = @($Sid.Value, 'S-1-5-18', 'S-1-5-32-544')
  if ($acl.GetOwner($sidType).Value -ne $Sid.Value) {
    throw "O caminho nao pertence a conta muse-ssh: $Path"
  }
  foreach ($ace in $acl.GetAccessRules($true, $true, $sidType)) {
    if ($ace.AccessControlType -eq 'Allow' -and $ace.IdentityReference.Value -notin $allowed) {
      throw "Permissoes amplas demais em $Path. Revise a ACL antes de continuar."
    }
  }
}

function Set-MuseKey {
  param([string]$Line, [switch]$Remove)
  $sid = Get-MuseAccount
  $userHome = Get-Item -LiteralPath ([Environment]::GetFolderPath('UserProfile')) -Force
  if (-not $userHome.PSIsContainer -or ($userHome.Attributes -band [IO.FileAttributes]::ReparsePoint)) {
    throw 'O perfil local esta redirecionado. Operacao cancelada.'
  }
  $dir = Join-Path $userHome.FullName '.ssh'
  $path = Join-Path $dir 'authorized_keys'
  if (-not (Test-Path -LiteralPath $dir)) {
    if ($Remove) { return $false }
    New-Item -Path $dir -ItemType Directory | Out-Null
  }
  Assert-MuseKeyPath $dir $sid $true
  if (-not (Test-Path -LiteralPath $path)) {
    if ($Remove) { return $false }
    New-Item -Path $path -ItemType File | Out-Null
  }
  Assert-MuseKeyPath $path $sid $false

  $utf8 = New-Object System.Text.UTF8Encoding($false, $true)
  $stream = [IO.File]::Open($path, [IO.FileMode]::Open, [IO.FileAccess]::ReadWrite, [IO.FileShare]::None)
  try {
    if ($stream.Length -gt 1MB) { throw 'authorized_keys grande demais para editar com seguranca.' }
    $copy = New-Object System.IO.MemoryStream
    try { $stream.CopyTo($copy); $data = $copy.ToArray() } finally { $copy.Dispose() }
    $old = $utf8.GetString($data)
    if ($old.StartsWith([string][char]0xfeff) -or $old.Contains([string][char]0)) {
      throw 'Use authorized_keys em UTF-8 sem BOM ou ASCII. Nenhuma chave foi alterada.'
    }
    $next = Update-MuseKeyText -Existing $old -Line $Line -Remove:$Remove
    if ($next -ceq $old) { return $false }
    if ($Remove) {
      $stream.Position = 0
      $bytes = $utf8.GetBytes($next)
    } else {
      $stream.Position = $stream.Length
      $bytes = $utf8.GetBytes($next.Substring($old.Length))
    }
    $stream.Write($bytes, 0, $bytes.Length)
    $stream.SetLength($stream.Position)
    $stream.Flush($true)
    return $true
  } finally { $stream.Dispose() }
}
