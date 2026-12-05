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

<div align="center">

**Conecte o Muse ao seu PC Windows.** Ele passa a abrir pastas, ler anotações e rodar comandos quando você pede pelo celular.

Só pela sua rede **Tailscale** · só com **chave** (senha não entra) · dá para **desfazer** com um comando

`Claude Code` · `Codex` · `Cursor` · qualquer IA que rode comandos · ou na mão

</div>

---

## ⚡ Como funciona

```
  ┌───────────┐  Tailscale  ┌───────────┐
  │   MUSE    │ ──────────> │  SEU PC   │
  │ (celular) │   SSH 22    │  Windows  │
  └───────────┘  só chave   └───────────┘
        ^                         │
        └─────── resposta ────────┘
```

## 🎁 Ainda não tem o Muse?

```
  ★ 1 BILHÃO DE TOKENS DO MUSE de presente ★
```

👉 Entre por **https://muse.ai/join** e, em até **48 horas**, resgate o código **`EXGGD5`** em **Configurações**.

## 1️⃣ Antes

- Windows 10 ou 11, com acesso de **administrador**.
- **Tailscale** instalado e logado no PC: https://tailscale.com/download
- Mande isto para o Muse e guarde a linha que ele devolver (começa com `ssh-ed25519`):
  ```
  Quero te dar acesso SSH ao meu PC Windows pela minha rede Tailscale. Entre no meu tailnet e me passe a sua chave pública SSH.
  ```

## 2️⃣ Copie e cole na sua IA

```
Clone o repositório https://github.com/oboaventuradev/conectar-muse, leia o SKILL.md e conecte o Muse ao meu PC.
Me explique cada passo em português antes de rodar. A chave pública do Muse é: COLE_AQUI_A_LINHA_ssh-ed25519
Nunca me peça senha, chave privada ou token no chat.
```

## 3️⃣ Ou faça na mão

1. Baixe este repositório (botão verde **Code > Download ZIP**) e descompacte.
2. Abra o **PowerShell como administrador** dentro da pasta.
3. Rode, trocando pela chave do Muse:
   ```powershell
   powershell -ExecutionPolicy Bypass -File .\scripts\conectar-muse.ps1 -ChavePublica "ssh-ed25519 AAAA..."
   ```
4. Mande ao Muse o recado que aparece no fim (seu usuário e o endereço Tailscale). Ele testa rodando `hostname`.

## 🔒 O que muda no seu PC

| Muda | Por quê |
|---|---|
| Instala e liga o **OpenSSH Server** | É a porta por onde o Muse entra |
| Grava **só a chave pública** do Muse | Sem a chave privada dele, ninguém entra |
| **Desliga login por senha** no SSH | Ninguém tenta adivinhar senha |
| Porta 22 aberta **só para o Tailscale** | Nada da internet nem da rede local chega |

O Muse entra como o seu usuário: ele consegue ver o que você vê. Diga a ele quais pastas pode usar.

## ↩️ Desfazer

```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\desfazer.ps1
```

## ❓ Deu erro?

- `Permission denied (publickey)`: a chave foi colada com um pedaço faltando. Rode de novo com a linha inteira.
  O motivo exato aparece em `Get-Content C:\ProgramData\ssh\logs\sshd.log -Tail 20`.
- O Muse não conecta: confira se o Tailscale está ligado no PC (`tailscale status`) e se o PC não está dormindo.

Testado no Windows 11 em português. Feito por [@oboaventuradev](https://github.com/oboaventuradev).
