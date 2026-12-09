```
+------------------------------------------------------------+
|                                                            |
|    __  __ _   _ ____  _____    _   _  ___    ____   ____   |
|   |  \/  | | | / ___|| ____|  | \ | |/ _ \  |  _ \ / ___|  |
|   | |\/| | | | \___ \|  _|    |  \| | | | | | |_) | |      |
|   | |  | | |_| |___) | |___   | |\  | |_| | |  __/| |___   |
|   |_|  |_|\___/|____/|_____|  |_| \_|\___/  |_|    \____|  |
|                                                            |
|        a IA da Meta  >>>  dentro do seu computador         |
|                                                            |
+------------------------------------------------------------+
```

# Conectar o Muse ao PC Windows

Dá para rodar comandos pelo Muse no celular usando OpenSSH e Tailscale. Este guia gerencia **só a chave pública** de uma conta local padrão chamada `muse-ssh`. Os scripts não instalam nem reiniciam o OpenSSH, não alteram o firewall e nunca gravam a chave no arquivo de administradores.

## Já usava a primeira versão?

**Não rode o `desfazer.ps1` antigo.** Ele pode desligar conexões SSH de que você depende. A versão nova não migra a instalação antiga. Pelo acesso local ao PC, peça ao administrador para:

1. Remover somente as entradas do Muse (comentário final `muse-conectar`) em `%ProgramData%\ssh\administrators_authorized_keys` e no `.ssh\authorized_keys` do perfil usado na instalação antiga. Preserve as demais chaves e encerre as sessões antigas do Muse.
2. Revisar o bloco gerenciado da configuração do OpenSSH e as regras do firewall antes de mudar qualquer coisa. A versão antiga não guardava o estado completo do serviço e do firewall; não restaure o `.bak` às cegas, pois ele podia ser sobrescrito.
3. Verificar as conexões SSH de que você já depende. Só depois configure a conta nova.

## Antes de instalar a chave

- Use Windows 10/11 e Windows PowerShell 5.1 de 64 bits. Crie uma conta **local padrão** chamada `muse-ssh` e entre nela uma vez. Não use sua conta pessoal nem adicione essa conta ao grupo Administradores.
- Configure o OpenSSH e o Tailscale separadamente. Peça ao administrador para restringir a autenticação da conta `muse-ssh` a chaves, garantindo que o OpenSSH leia o arquivo padrão `.ssh/authorized_keys` do perfil. Não mude a autenticação das outras contas.
- Confirme na sua rede Tailscale o **IPv4 do dispositivo do Muse**, não o IPv4 do PC. Restrinja o acesso SSH do Muse ao par correto na política do Tailscale e revise as regras efetivas do Firewall do Windows. Não libere SSH para a internet ou para a LAN para fazer o Muse funcionar. Uma regra para toda a faixa do Tailscale não equivale a autorizar um único dispositivo.
- Dê à conta só as permissões dos projetos que ela precisa. Uma pasta mencionada no chat não é uma barreira de segurança: o Muse pode executar comandos e acessar tudo que a conta conseguir acessar.

[Configuração do OpenSSH no Windows](https://learn.microsoft.com/en-us/windows-server/administration/OpenSSH/openssh-server-configuration) · [Políticas do Tailscale](https://tailscale.com/docs/features/access-control/grants)

## Instalar e testar

Na sessão da conta `muse-ssh`, abra o **Windows PowerShell sem elevar**, na pasta do repositório. Use a chave pública Ed25519 que o Muse informou e substitua o IP de exemplo:

```powershell
powershell -NoProfile -File .\scripts\conectar-muse.ps1 -ChavePublica "ssh-ed25519 AAAA..." -IpMuse "100.100.2.3"
```

A entrada gerenciada aceita a chave a partir do IP fornecido e desabilita encaminhamentos de SSH. Se a política de execução bloquear o arquivo baixado, revise e libere apenas os scripts que você conferiu, conforme a política do seu PC. Não altere a política do computador para rodar este guia.

Peça ao Muse para conectar como `muse-ssh` no **IPv4 Tailscale do PC** e testar `hostname` e `whoami`. Confirme que conexões SSH preexistentes continuam funcionando. O teste do Muse é separado dos testes automatizados de sintaxe e edição do arquivo de chaves.

## Desfazer

Na mesma conta, sem elevar:

```powershell
powershell -NoProfile -File .\scripts\desfazer.ps1
```

Remove só a entrada criada por este guia. Não desliga nem reinicia o SSH e não modifica o firewall. Encerre separadamente as sessões do Muse que já estiverem abertas. Se o IP do Muse mudar ou você precisar trocar a chave, revogue a entrada antiga antes de instalar a nova.

## 🎁 Ainda não tem o Muse?

```
  ★ 1 BILHÃO DE TOKENS DO MUSE de presente ★
```

👉 Entre por **https://muse.ai/join** e, em até **48 horas**, resgate o código **`EXGGD5`** em **Configurações**.

Feito por [@oboaventuradev](https://github.com/oboaventuradev).
