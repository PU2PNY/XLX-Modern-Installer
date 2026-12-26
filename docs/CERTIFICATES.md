# Participation certificates / Certificados de participação

[English](#english) | [Português](#português)

## English

Certificates are **optional** and part of the XLX Modern dashboard; no external generator is used.

### At installation

The installer asks whether to enable certificates (`--certificates=yes|no`) and which country calendar to use (`--cert-country=CODE`).

Calendars: `INTL` (default), `BR`, `PT`, `US`, `GB`, `ES`, `FR`, `DE`, `IT`, `AR`, `MX`, `CA`, `AU`, `JP`.

`INTL` contains: New Year, World Radio Day (13 Feb), International Women's Day, World Amateur Radio Day (18 Apr), World Telecommunication Day (17 May), Christmas and the reflector anniversary. With no special date, the standard participation certificate is used.

### Later, in the private Admin ("Certificates")

No reinstall is needed:

- turn certificates on or off;
- change the country calendar;
- include or exclude the international dates;
- set the reflector anniversary (`MM-DD`);
- add your own special dates (label, `MM-DD`, optional subtitle);
- disable single dates.

Settings are stored in `/var/lib/xlx-certificates/settings.json`. Certificates already issued stay valid.

### How it works

- A certificate requires activity recorded on the reflector.
- Each one has its own ID and an HMAC signature made with a local secret kept outside the web folder.
- The QR code opens the validation page of your own dashboard (`?page=certificado`), which answers valid or invalid.
- Back up `/var/lib/xlx-certificates` and `/etc/xlx-certificates`. Never publish them: losing or changing the secret breaks validation of issued certificates.

## Português

Os certificados são **opcionais** e fazem parte do próprio painel XLX Modern; não há gerador externo.

### Na instalação

O instalador pergunta se você quer ativar (`--certificates=yes|no`) e qual calendário de país usar (`--cert-country=CODIGO`).

Calendários: `INTL` (padrão), `BR`, `PT`, `US`, `GB`, `ES`, `FR`, `DE`, `IT`, `AR`, `MX`, `CA`, `AU`, `JP`.

O `INTL` tem: Ano-Novo, Dia Mundial do Rádio (13/02), Dia Internacional da Mulher, Dia Mundial do Radioamador (18/04), Dia Mundial das Telecomunicações (17/05), Natal e aniversário do refletor. Sem data especial, sai o certificado de participação padrão.

### Depois, no Admin privado (seção "Certificados")

Não precisa reinstalar:

- ligar ou desligar os certificados;
- trocar o calendário do país;
- incluir ou tirar as datas internacionais;
- definir o aniversário do refletor (`MM-DD`, mês-dia);
- criar datas especiais próprias (nome, `MM-DD`, subtítulo opcional);
- desativar datas específicas.

Os ajustes ficam em `/var/lib/xlx-certificates/settings.json`. Certificados já emitidos continuam válidos.

### Como funciona

- O certificado exige atividade registrada no refletor.
- Cada um tem um ID próprio e uma assinatura HMAC feita com um segredo local, guardado fora da pasta do site.
- O QR Code abre a validação no seu próprio painel (`?page=certificado`), que responde válido ou inválido.
- Faça backup de `/var/lib/xlx-certificates` e `/etc/xlx-certificates`. Nunca publique: perder ou trocar o segredo invalida a conferência dos certificados emitidos.
