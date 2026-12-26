# XLX Modern Installer - XLXD reflector installer and dashboard for Debian 12

Install an **XLX multiprotocol amateur radio reflector** (XLXD) for **D-STAR, DMR and C4FM/YSF** on Debian 12, with a modern, multilingual web **dashboard**.

[![CI](https://github.com/PU2PNY/XLX-Modern-Installer/actions/workflows/ci.yml/badge.svg)](https://github.com/PU2PNY/XLX-Modern-Installer/actions/workflows/ci.yml)
[![Classic installer](https://github.com/PU2PNY/XLX-Modern-Installer/actions/workflows/beginner-installer-regression.yml/badge.svg)](https://github.com/PU2PNY/XLX-Modern-Installer/actions/workflows/beginner-installer-regression.yml)
[![License: MIT (original code)](https://img.shields.io/badge/license-MIT%20(original%20code)-blue)](LICENSE)
![Debian 12](https://img.shields.io/badge/Debian-12%20x86__64-a81d33)

**English** | [Português (Brasil)](README.pt-BR.md)

**Current release: v1.5.0**

[![XLX Modern dashboard for an XLXD reflector, showing live D-STAR, DMR and C4FM/YSF activity](docs/images/xlx-modern-dashboard.webp)](https://xlx026.net/)

**Live demo:** <https://xlx026.net/> (XLX026 Brasil, the reference reflector)

## Contents

- [Requirements](#requirements)
- [Quick install](#quick-install)
- [What the installer asks](#what-the-installer-asks)
- [Dashboard pages](#dashboard-pages)
- [Languages](#languages)
- [Participation certificates](#participation-certificates-optional)
- [Private Admin](#private-admin)
- [Updating and recovery](#updating-and-recovery)
- [Ports](#ports)
- [XLXD core protections](#xlxd-core-protections)
- [What is not included](#what-is-not-included)
- [FAQ and troubleshooting](#faq-and-troubleshooting)
- [Project status](#project-status)
- [Contributing, support, credits, licence](#contributing-and-support)

## Requirements

- A fresh **Debian 12 x86_64** server or VPS, with root access.
- At least **768 MB RAM** and **4 GB of free disk** on `/`.
- A **domain or subdomain pointing to the server** (needed for the dashboard address and HTTPS).
- A free XLX reflector ID (3 characters) and your callsign.
- Access to your provider or router firewall to open the [ports](#ports).

## Quick install

```bash
apt-get update
apt-get install -y git ca-certificates
cd /usr/src
git clone https://github.com/PU2PNY/XLX-Modern-Installer.git
cd XLX-Modern-Installer
bash start.sh
```

One SSH session is enough. `start.sh` asks the questions, shows a final review and then installs on its own. It refuses to overwrite an existing XLXD installation. To test the server first without changing anything: `bash install.sh --check`.

Options can also be given on the command line:

```bash
bash start.sh --ui-lang=en --lang=es --certificates=yes --cert-country=ES
```

| Option | Values | Meaning |
|---|---|---|
| `--ui-lang=` | `pt-BR`, `en` | Language of the installer |
| `--lang=` | `pt-BR`, `en`, `es`, `fr`, `de`, `it` | Language of the dashboard |
| `--certificates=` | `yes`, `no` | Participation certificates |
| `--cert-country=` | `INTL`, `BR`, `PT`, `US`, `GB`, `ES`, `FR`, `DE`, `IT`, `AR`, `MX`, `CA`, `AU`, `JP` | Certificate date calendar |

## What the installer asks

First the installer language (Portuguese or English), then:

- reflector ID, domain, sysop e-mail and callsign;
- country, city/region, time zone and dashboard texts;
- dashboard language;
- HTTPS, Echo Test, number of modules and YSF settings;
- private Admin address and login;
- certificates (yes/no) and, if yes, the country calendar.

Suggested values are accepted with Enter.

It installs the XLXD core, the optional XLX Echo, Nginx + PHP-FPM, the dashboard, the private Admin, native APRS/D-PRS, the callsign directory (RadioID, with local corrections that survive refreshes), CallingHome and health monitoring.

## Dashboard pages

| Page | What you see |
|---|---|
| Live | Who is transmitting now (callsign, protocol, module) and the last 24 hours of activity |
| Connected | Connected stations, with filters |
| Modules | How to access each module, and module cards |
| Ranking | Longest connected, most transmissions, most airtime, busy hours and modules |
| Reflectors | Worldwide XLX reflector list with search |
| APRS / D-PRS | Observed positions and APRS messages (uses module B) |
| Certificates | Participation certificates with QR verification (optional) |

The dashboard only shows positions that were really observed by APRS/D-PRS/GPS. A registered hotspot or repeater location is not treated as the operator's GPS.

Each installed dashboard also gets search-engine basics in its own language: a title and description per page, canonical links, `sitemap.xml`, `robots.txt` and structured data.

## Languages

| Part | Languages |
|---|---|
| Installer | Portuguese (Brazil), English |
| Dashboard | Portuguese (Brazil), English, Spanish, French, German, Italian |
| Private Admin | Portuguese (Brazil), English |

The installer and dashboard languages are chosen independently.

## Participation certificates (optional)

Stations with recorded activity can generate a certificate with a QR code that anyone can verify. You choose during installation whether to enable it and which calendar of special dates to use. With no special date, the standard participation certificate is used. Dates can be changed later in the Admin, without reinstalling. See the [certificate guide](docs/CERTIFICATES.md).

## Private Admin

The Admin is not linked from the public menu, and you choose its address during installation. It covers service status and ports, logs, backups, health, RadioID database, whitelist/blacklist, interlinks, XLXD restart and certificate settings. It has no web terminal. Use it over HTTPS.

## Updating and recovery

Do **not** run the full installer again on a working reflector.

```bash
cd /usr/src/XLX-Modern-Installer
git pull --ff-only
sudo bash update.sh --check    # validates only
sudo bash update.sh --apply    # updates the dashboard, with backup and rollback script
```

`update.sh` updates the dashboard only; it does not rebuild XLXD. Guides: [updating](docs/UPDATING.md) and [update and recovery](docs/UPDATE-RECOVER-XLX.en.md). Backups are kept under `/var/backups/xlx-reflector/`. Back up `/xlxd/callinghome.php`: it proves you own your reflector ID.

## Ports

The installer does not configure your firewall. Open the ports for the protocols you use (for example 80/443 TCP for the web, 62030 UDP for MMDVM DMR, 42000 UDP for YSF). Full list: [XLX firewall ports](docs/XLX-FIREWALL-PORTS.en.md).

## XLXD core protections

The installer sets up a protected XLXD core and a hardened web server by default. If the protected core does not start on your server, the installer puts the standard core back automatically.

Need to go back later?

```bash
sudo bash scripts/xlxd-protected-core.sh --rollback
```

To skip it, install with `--standard-core`. The core runs on XLX026; radio tests on other reflectors are still welcome. No vocoder or transcoder is bundled. Report a vulnerability privately, as described in [SECURITY.md](SECURITY.md).

## What is not included

These belong to the Brazilian XLX026 site and are not in the public package: ANATEL exam simulator, ANATEL callsign lookup, XLX026 support page, WhatsApp button and XLX026 logo.

## FAQ and troubleshooting

**Do I need AMBE hardware or a transcoder?**
DMR and C4FM/YSF interoperate without it. Audio conversion between D-STAR and those modes needs a transcoder, which this project does not include.

**HTTPS failed. Is the installation lost?**
No. The dashboard stays available over HTTP. Check that the domain points to the server and that ports 80/443 are open, then run `xlx-modern-https-retry YOUR-DOMAIN YOUR-EMAIL`. Let's Encrypt limits how often certificates can be requested.

**The installer says XLXD already exists.**
That is a safety stop. Use `update.sh` for the dashboard, or read the [recovery guide](docs/UPDATE-RECOVER-XLX.en.md).

**My reflector is not in the public XLX list.**
Check that `xlxd.service` is active, the server IP it uses, DNS, the firewall and the logs. See [files and logs](docs/XLX-FILES-LOGS.en.md).

**How do I check the server health?**
`sudo bash scripts/health-check.sh` (read-only).

**Can I use a Raspberry Pi or another distribution?**
The supported target is Debian 12 x86_64 only.

**How do I fix a wrong name or callsign in the list?**
Use `xlx-user-directory --help`. Local corrections survive database refreshes.

## Project status

Actively maintained; XLX026 Brasil is the production reference. Before relying on a release, test it on a clean server. See the [changelog](CHANGELOG.md), [features](docs/FEATURES.md) and [security policy](SECURITY.md).

## Contributing and support

- [Contributing](CONTRIBUTING.md): fixes, translations and calendars are welcome.
- [Support](SUPPORT.md): what to check and what to send. Never post passwords or tokens.
- [All documentation](docs/README.md)

## Credits

Built on **XLXD** by Jean-Luc Deltombe (LX3JL) and Luc Engelmann (LX1IQ), and on the installer work of Daniel K. (PP5PK). Maintained by Dario Nunes (PU2PNY), XLX026 Brasil. Full list in [CREDITS.md](CREDITS.md).

## Licence

The [MIT licence](LICENSE) covers only this project's original code. XLXD (GPL) and other components keep their own licences: see [THIRD_PARTY_LICENSES.md](THIRD_PARTY_LICENSES.md) and [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md).
