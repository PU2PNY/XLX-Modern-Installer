# XLX Modern Installer - instalador de refletor XLXD e painel para Debian 12

Instale um **refletor XLX multiprotocolo de radioamador** (XLXD) para **D-STAR, DMR e C4FM/YSF** no Debian 12, com **painel web** moderno e em vários idiomas.

[![CI](https://github.com/PU2PNY/XLX-Modern-Installer/actions/workflows/ci.yml/badge.svg)](https://github.com/PU2PNY/XLX-Modern-Installer/actions/workflows/ci.yml)
[![Classic installer](https://github.com/PU2PNY/XLX-Modern-Installer/actions/workflows/beginner-installer-regression.yml/badge.svg)](https://github.com/PU2PNY/XLX-Modern-Installer/actions/workflows/beginner-installer-regression.yml)
[![License: MIT (original code)](https://img.shields.io/badge/license-MIT%20(original%20code)-blue)](LICENSE)
![Debian 12](https://img.shields.io/badge/Debian-12%20x86__64-a81d33)

[English](README.md) | **Português (Brasil)**

**Versão atual: v1.5.0**

[![Painel XLX Modern de um refletor XLXD mostrando atividade D-STAR, DMR e C4FM/YSF ao vivo](docs/images/xlx-modern-dashboard.webp)](https://xlx026.net/)

**Demonstração ao vivo:** <https://xlx026.net/> (XLX026 Brasil, o refletor de referência)

## Índice

- [Requisitos](#requisitos)
- [Instalação rápida](#instalação-rápida)
- [O que o instalador pergunta](#o-que-o-instalador-pergunta)
- [Páginas do painel](#páginas-do-painel)
- [Idiomas](#idiomas)
- [Certificados de participação](#certificados-de-participação-opcionais)
- [Admin privado](#admin-privado)
- [Atualização e recuperação](#atualização-e-recuperação)
- [Portas](#portas)
- [Proteções do núcleo XLXD](#proteções-do-núcleo-xlxd)
- [O que não vem incluído](#o-que-não-vem-incluído)
- [Perguntas frequentes](#perguntas-frequentes-e-problemas)
- [Situação do projeto](#situação-do-projeto)
- [Contribuição, suporte, créditos, licença](#contribuição-e-suporte)

## Requisitos

- Servidor ou VPS **Debian 12 x86_64** limpo, com acesso root.
- No mínimo **768 MB de RAM** e **4 GB livres** em `/`.
- **Domínio ou subdomínio apontando para o servidor** (para o endereço do painel e o HTTPS).
- Um ID de refletor XLX livre (3 caracteres) e o seu indicativo.
- Acesso ao firewall do provedor ou roteador para abrir as [portas](#portas).

## Instalação rápida

```bash
apt-get update
apt-get install -y git ca-certificates
cd /usr/src
git clone https://github.com/PU2PNY/XLX-Modern-Installer.git
cd XLX-Modern-Installer
bash start.sh
```

Basta uma sessão SSH. O `start.sh` faz as perguntas, mostra uma revisão final e depois instala sozinho. Ele se recusa a sobrescrever um XLXD existente. Para testar o servidor sem alterar nada: `bash install.sh --check`.

Também dá para informar opções na linha de comando:

```bash
bash start.sh --ui-lang=pt-BR --lang=pt-BR --certificates=yes --cert-country=BR
```

| Opção | Valores | Para quê |
|---|---|---|
| `--ui-lang=` | `pt-BR`, `en` | Idioma do instalador |
| `--lang=` | `pt-BR`, `en`, `es`, `fr`, `de`, `it` | Idioma do painel |
| `--certificates=` | `yes`, `no` | Certificados de participação |
| `--cert-country=` | `INTL`, `BR`, `PT`, `US`, `GB`, `ES`, `FR`, `DE`, `IT`, `AR`, `MX`, `CA`, `AU`, `JP` | Calendário de datas dos certificados |

## O que o instalador pergunta

Primeiro o idioma do instalador (português ou inglês) e depois:

- ID do refletor, domínio, e-mail e indicativo do responsável;
- país, cidade/região, fuso horário e textos do painel;
- idioma do painel;
- HTTPS, Echo Test, quantidade de módulos e dados do YSF;
- endereço e acesso do Admin privado;
- certificados (sim/não) e, se sim, o calendário do país.

Os valores sugeridos são aceitos com Enter.

São instalados: núcleo XLXD, XLX Echo (opcional), Nginx + PHP-FPM, painel, Admin privado, APRS/D-PRS nativo, base de indicativos (RadioID, com correções locais que sobrevivem às atualizações), CallingHome e monitoramento de saúde.

## Páginas do painel

| Página | O que mostra |
|---|---|
| Ao Vivo | Quem está transmitindo agora (indicativo, protocolo, módulo) e as últimas 24 horas |
| Conectados | Estações conectadas, com filtros |
| Módulos | Como acessar cada módulo, com cartões |
| Ranking | Mais tempo conectado, mais transmissões, mais tempo falando, horários e módulos |
| Refletores | Lista mundial de refletores XLX com busca |
| APRS / D-PRS | Posições observadas e mensagens APRS (usa o módulo B) |
| Certificados | Certificados de participação com QR de validação (opcional) |

O painel só mostra posição realmente observada por APRS/D-PRS/GPS. O endereço cadastrado de um hotspot ou repetidora não é tratado como GPS do operador.

Cada painel instalado também recebe o básico de busca (SEO) no idioma escolhido: título e descrição por página, links canônicos, `sitemap.xml`, `robots.txt` e dados estruturados.

## Idiomas

| Parte | Idiomas |
|---|---|
| Instalador | Português (Brasil), inglês |
| Painel | Português (Brasil), inglês, espanhol, francês, alemão, italiano |
| Admin privado | Português (Brasil), inglês |

O idioma do instalador e o do painel são escolhidos separadamente.

## Certificados de participação (opcionais)

Estações com atividade registrada podem gerar um certificado com QR Code que qualquer pessoa confere. Na instalação você decide se ativa e qual calendário de datas especiais usar. Sem data especial, sai o certificado de participação padrão. As datas podem ser mudadas depois no Admin, sem reinstalar. Veja o [guia de certificados](docs/CERTIFICATES.md).

## Admin privado

O Admin não aparece no menu público e o endereço dele é escolhido por você na instalação. Tem status dos serviços e portas, logs, backups, saúde, base RadioID, listas de liberação e bloqueio, interlinks, reinício do XLXD e ajustes de certificados. Não tem terminal no navegador. Use por HTTPS.

## Atualização e recuperação

**Não** rode o instalador completo de novo num refletor que já funciona.

```bash
cd /usr/src/XLX-Modern-Installer
git pull --ff-only
sudo bash update.sh --check    # só confere
sudo bash update.sh --apply    # atualiza o painel, com backup e script de volta
```

O `update.sh` atualiza só o painel; não recompila o XLXD. Guias: [atualização](docs/UPDATING.md) e [atualização e recuperação](docs/ATUALIZAR-RECUPERAR-XLX.pt-BR.md). Os backups ficam em `/var/backups/xlx-reflector/`. Guarde uma cópia do `/xlxd/callinghome.php`: ele prova que o ID do refletor é seu.

## Portas

O instalador não configura o firewall. Abra as portas dos protocolos que você usa (por exemplo 80/443 TCP para o site, 62030 UDP para DMR MMDVM, 42000 UDP para YSF). Lista completa: [firewall e portas](docs/FIREWALL-PORTAS-XLX.pt-BR.md).

## Proteções do núcleo XLXD

O instalador já ativa por padrão um núcleo XLXD protegido e um servidor web reforçado. Se o núcleo protegido não iniciar no seu servidor, o instalador volta sozinho para o núcleo padrão.

Quer voltar depois?

```bash
sudo bash scripts/xlxd-protected-core.sh --rollback
```

Para não usar, instale com `--standard-core`. Esse núcleo roda no XLX026; testes de rádio em outros refletores ainda são bem-vindos. Nenhum vocoder ou transcodificador é incluído. Falhas de segurança devem ser avisadas em particular, como explica o [SECURITY.md](SECURITY.md).

## O que não vem incluído

São itens do site brasileiro XLX026 e ficam fora do pacote público: simulado ANATEL, consulta de indicativo ANATEL, página de suporte do XLX026, botão de WhatsApp e logotipo XLX026.

## Perguntas frequentes e problemas

**Preciso de hardware AMBE ou transcodificador?**
DMR e C4FM/YSF conversam sem isso. A conversão de áudio entre D-STAR e esses modos exige um transcodificador, que este projeto não inclui.

**O HTTPS falhou. Perdi a instalação?**
Não. O painel continua em HTTP. Confira se o domínio aponta para o servidor e se as portas 80/443 estão abertas e rode `xlx-modern-https-retry SEU-DOMINIO SEU-EMAIL`. O Let's Encrypt limita a quantidade de pedidos de certificado.

**O instalador diz que o XLXD já existe.**
É uma trava de segurança. Use o `update.sh` para o painel ou leia o [guia de recuperação](docs/ATUALIZAR-RECUPERAR-XLX.pt-BR.md).

**Meu refletor não aparece na lista pública XLX.**
Confira se o `xlxd.service` está ativo, o IP que ele usa, o DNS, o firewall e os logs. Veja [arquivos e logs](docs/ARQUIVOS-LOGS-XLX.pt-BR.md).

**Como vejo a saúde do servidor?**
`sudo bash scripts/health-check.sh` (somente leitura).

**Funciona em Raspberry Pi ou outra distribuição?**
O alvo suportado é apenas Debian 12 x86_64.

**Como corrijo um nome ou indicativo errado na lista?**
Use `xlx-user-directory --help`. As correções locais sobrevivem às atualizações da base.

## Situação do projeto

Mantido ativamente; o XLX026 Brasil é a referência em produção. Antes de confiar numa versão, teste em um servidor limpo. Veja o [histórico de mudanças](CHANGELOG.md), os [recursos](docs/FEATURES.md) e a [política de segurança](SECURITY.md).

## Contribuição e suporte

- [Como contribuir](CONTRIBUTING.md): correções, traduções e calendários são bem-vindos.
- [Suporte](SUPPORT.md): o que conferir e o que enviar. Nunca publique senhas ou tokens.
- [Toda a documentação](docs/README.md)

## Créditos

Construído sobre o **XLXD** de Jean-Luc Deltombe (LX3JL) e Luc Engelmann (LX1IQ) e sobre o instalador de Daniel K. (PP5PK). Mantido por Dario Nunes (PU2PNY), XLX026 Brasil. Lista completa em [CREDITS.md](CREDITS.md).

## Licença

A [licença MIT](LICENSE) vale só para o código original deste projeto. O XLXD (GPL) e os demais componentes mantêm suas licenças: veja [THIRD_PARTY_LICENSES.md](THIRD_PARTY_LICENSES.md) e [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md).
