---
name: conectar-muse
description: Ajuda a conectar ou revogar o acesso do Muse ao PC Windows por OpenSSH e Tailscale, usando uma conta local padrão dedicada.
---

# Conectar o Muse ao Windows

Leia o README deste repositório antes de operar. A versão atual gerencia apenas a chave pública na conta padrão local `muse-ssh`; não instala, inicia, para ou reconfigura o OpenSSH e não altera o firewall.

1. Explique que o Muse executa comandos com as permissões da conta dedicada. O acesso a pastas depende das permissões do Windows.
2. Se a versão anterior já foi usada, não rode o script antigo de reversão. Siga a seção de migração do README pelo acesso local ao PC antes de instalar a chave nova.
3. Confirme a conta padrão, o OpenSSH já configurado, a política de rede e o IPv4 Tailscale **exato do Muse**. Não adivinhe o IP. Não peça senha, chave privada ou token no chat.
4. Mostre o comando do README e peça autorização antes de rodar. Rode sem elevar, na sessão da conta `muse-ssh`. Não substitua a conta dedicada por um administrador, nem relaxe permissões se o script parar.
5. Teste com `hostname` e `whoami` a partir do Muse. Não trate a presença de um serviço local como confirmação de que o Muse conseguiu entrar.
6. Para revogar, use o script novo na mesma conta. Encerre separadamente as sessões já abertas. Não desligue o SSH para revogar o Muse.
