# Third-party licences

Checked against the upstream pages on 2026-12-25. "Not stated upstream" means no licence was found; it does not grant any permission. Each component keeps its own terms; the root [MIT licence](LICENSE) covers only original XLX Modern material.

| Component | Author | Licence | Use here | Source |
|---|---|---|---|---|
| XLXD | LX3JL, LX1IQ | GPL v3 (README; source headers say "version 3 or later") | Reflector core | https://github.com/LX3JL/xlxd |
| XLXD fork | PP5PK, from LX3JL | Repository has an Unlicense file; source headers keep GPL v3 or later. Treat XLXD code as GPL | Built by the installer | https://github.com/PP5PK/xlxd |
| XLX_Installer | Daniel K. PP5PK | The Unlicense | Vendored installer base | https://github.com/PP5PK/XLX_Installer |
| XLXEcho (and PP5PK fork) | Nuno Silva (narspt) | GPL v3 or later (source header) | Optional echo service | https://github.com/narspt/XLXEcho |
| XLXD-2.6.0 | ik4nzd, from LX3JL | GPL v3 (README; source headers) | Experimental core recipes | https://github.com/ik4nzd/XLXD-2.6.0 |
| xombe | x0rro | MIT | Experimental only | https://github.com/x0rro/xombe |
| XLX-SoftAMBE_Installer | PP5PK | The Unlicense at root; bundled patch carries other notices, including GPL | Laboratory reference only | https://github.com/PP5PK/XLX-SoftAMBE_Installer |
| mbelib | szechyjs | ISC (see its COPYRIGHT); codec patents may apply | Laboratory reference only | https://github.com/szechyjs/mbelib |
| OP25 | boatbod and contributors | GPL v3 or later in the files inspected | Laboratory reference only | https://github.com/boatbod/op25 |
| qrcodejs | davidshimjs | MIT ([copy](dashboard/assets/vendor/qrcodejs-LICENSE)) | Shipped with the dashboard | https://github.com/davidshimjs/qrcodejs |
| Open-Meteo data | Open-Meteo.com | CC BY 4.0 (data); the free API has non-commercial usage limits | Weather widget | https://open-meteo.com/en/licence |
| RadioID.net data | RadioID.net | Not stated upstream (not verified) | Callsign directory | https://radioid.net/ |

Other online services (NOAA SWPC, ipwho.is, QRZ.com, APRS-IS, OpenStreetMap) are used under their own terms, which were not reviewed here.

No vocoder or transcoder is bundled. Copyright licences do not settle codec patent questions.
