# Xombe V4 — produção aprovada pelo operador (2026-11-26)

**Estado:** V4 ativo em XLX026, com início automático habilitado. O operador autorizou a adoção. A validação auditiva final em rádios reais após V4 continua pendente; não declarar HW PASS sem essa escuta.

## Direção e ganho

- D-STAR → DMR/YSF: ajuste adicional aplicado por stream com `xombe_xc_set_dstar_to_dmr_gain(-0.5f)`.
- DMR/YSF → D-STAR: comportamento upstream preservado.
- Ganho padrão da biblioteca = zero; somente o AMBED direto opt-in configura ganho.
- O V3 anterior aplicava +0,5 no sentido DMR→D-STAR por engano e falhou 8/88 testes. Foi removido da execução e substituído por V2 enquanto V4 era corrigido. Não usar V3.

## Fontes fixadas

- PP5PK XLX-SoftAMBE_Installer: `eff797298744f3b2e1db7bb5b9424db18a03827b`; patch SHA Git blob `dca3f9015edf017458f192b744c5b78889769258`.
- PP5PK XLXD: `f10f91bdc5c19ad5b435d96a6595f945403e093a`.
- x0rro/xombe: `2f0a8e744645b51c1749a39c8a4ee581fef1f20a`, licença MIT.
- XLX026 adapter/gain: `ambed-adapter-v4.patch`, `xombe-gain-v4.patch`.

## Rebuild

Em Debian 12 de laboratório, como usuário sem privilégios, com git, CMake, make, GCC/G++ e Python 3:

```bash
bash build.sh /tmp/xombe-v4-build
```

O script verifica hashes, aplica patches, executa CMake/CTest (88 testes) e compila AMBED. Não instala nem inicia serviços.

## Evidência

- DOC: fontes e patches pinados; xombe MIT.
- SW: build AMBED V4 PASS; CTest 88/88 PASS com ganho opt-in desligado por padrão.
- ENV: V4 executou 100 frames UDP isolados (50 por direção), duas sessões e sem falha de protocolo.
- PROD: V4 ativo, AMBED PID 1153868, XLXD PID 1298 inalterado; UDP ping PASS. Reiniciado somente AMBED após confirmar ausência de streams ativos.
- OPERATOR: autorização explícita para adoção.
- HW: escuta de rádio após V4 ainda pendente. RMS/sem clipping em amostras sintéticas não prova áudio RF.

## Estado de produção e rollback

- Serviço atual: `xlx-softambe.service` executa o binário Xombe V4 via drop-in persistente `/etc/systemd/system/xlx-softambe.service.d/90-xombe-approved.conf`.
- `xlx-softambe.service` enabled; `xlx-unified-voice.service` disabled para evitar conflito na inicialização.
- XLXD não foi reiniciado.
- Backup privado e configuração anterior: `/opt/xlx026-backups/CODEC_AUDIT_BASELINE_20261126_094909Z/xombe-v4-prechange`; backup de baseline: `.../xombe-approval-prechange`. Não publicar backups privados.
- Para rollback imediato após cessar streams: trocar ExecStart para binário V2, daemon-reload e reiniciar somente AMBED; V2 permanece em `/opt/xlx-softambe/bin/ambed-xombe-gain-v2-20261126`. Para retornar ao caminho xuvd legado, usar o script validado `/opt/xlx026-backups/SOFTAMBE_PRE_SWITCH_20261103_191457Z/ROLLBACK.sh` somente após `--check` e janela sem TX.
- Não atualizar XLXD core nem alterar painel por causa deste codec. Integração do instalador público ainda é um trabalho separado; esta PR publica receita reproduzível e evidência, não uma release completa do instalador.

## Recuperação do Xombe V9 do XLX026

A inspeção de 2026-11-27 correlacionou o executável ativo com o build de laboratório `f59ddbbc4d9e9851d01fd6ea79c2d082780702fd2f0f7a70e1065da3614f5f24`. Para reconstruir, selecione explicitamente o perfil da instância:

```bash
bash build.sh /tmp/xombe-v9-recovery xlx026-v9
```

O perfil aplica o ganho direcional observado nas fontes do binário ativo (`-0.5` e `4.984032904` em log2 de amplitude). Esses valores pertencem à recuperação desse perfil. Use V4 em uma avaliação genérica. A compilação roda CTest e só produz arquivos locais. A qualidade auditiva em rádios reais deve ser avaliada separadamente.


## XLX026 G3-NAT + XOMBE V13 — 2026-11-30

This is the production-reference XLXD profile for the installed XOMBE V13 transcoder. It is separate from the generic V4/V9 Xombe laboratory recipes above.

### Build and protocol scope

Build a fresh checkout without installing or restarting services:

```bash
bash build-xlxd-g3-nat-v13.sh /tmp/xlxd-g3-nat-v13
```

The script pins `ik4nzd/XLXD-2.6.0` at `a79a3bf8d883bd35911a34648d71e6980726b4e8`, applies `xlxd-g3-nat-xombe-v13.patch`, then builds only. The patch retains five modules and nine registered protocols: DExtra, DPlus, DCS, XLX, DMR+, DMR MMDVM, YSF, G3 and IMRS. **M17, NXDN and P25 remain disabled and are not restored.**

### Legacy AMBEDOS handshake

The active XLX026 XOMBE V13 accepts the legacy 17-byte open request:

- 7 bytes: `AMBEDOS`
- 8 bytes: reflector callsign
- 1 byte: input codec
- 1 byte: output codec

For D-STAR ↔ DMR/YSF, XLXD must send only the input and one output codec. Appending the two extra codec IDs creates an 18/19-byte request that this V13 instance ignores. Codec2/M17 and IMBE/P25 are not routed through this legacy transcoder path; same-mode audio is preserved.

Validated on the XLX026 host after deployment:

- D-STAR → DMR/YSF: 17-byte request, AMBEDSTD response, stream opened and closed.
- DMR/YSF → D-STAR: 17-byte request, AMBEDSTD response, stream opened and closed.
- Live XLXD DMR streams opened through AMBEd; observed frames returned 19/19 and 37/37, with 0 late, 0 unfilled and 0 drops.
- XLXD logged `Transcoder connected at 127.0.0.1`; all 13 UDP listener ports matched the pre-deploy set.
- The G3 handler loaded `/xlxd/xlxd.terminal` and reported module list `ABCDE`.

### Preserved production XOMBE

The running XOMBE V13 executable was not rebuilt, replaced or restarted. Its active SHA-256 remained `ef9f82ea4cde7448520c3236714c2c5e8884ca25815171ce0aad2fed8b5a2769`. Only XLXD was restarted to activate the compatible request format.

The deployed XLXD SHA-256 was `e613d0005adaf360a7c9ccaca64604112a3b05bc7eadb33ea024cd455f1a84e1`.

These checks establish the AMBEDOS negotiation and successful returned DMR frames. A final on-air audio/Terminal Mode listening check with the operator's ID52A remains a separate RF validation; synthetic or server-side tests alone do not prove speaker audio quality. The production backup is retained privately on the XLX026 host; never publish production binaries, private configuration or logs.


### Final ID52A Terminal Mode validation — 2026-11-30

The operator tested the Icom ID-52A in Terminal Mode against XLX026 module E (Echo/Test): the radio transmitted and received the echo audio successfully. This confirms the end-to-end Terminal Mode transmit/receive path for the echo test. Cross-mode D-STAR ↔ DMR/YSF should still be validated with a second station on the corresponding protocol; the echo test alone does not prove that separate cross-mode RF path.

## Perfil combinado de produção — G3/NAT + XOMBE V13 + TOT180 (2026-12-08)

A receita `build-xlxd-g3-nat-v13-combined.sh` reproduz o perfil XLXD G3/NAT usado pelo XLX026, incluindo XOMBE V13, o patch de DMR TX Pause, o patch YSF loop-pause keep-link e a implementação TOT180. O script fixa o upstream `ik4nzd/XLXD-2.6.0` no commit `a79a3bf8d883bd35911a34648d71e6980726b4e8`, compila e executa testes; não instala arquivos nem reinicia serviços.

```bash
bash experimental/xombe/build-xlxd-g3-nat-v13-combined.sh /tmp/xlxd-g3-tot180
```

O limite TOT180 é medido desde a abertura do stream e encerra somente a voz; o cliente permanece conectado. A trava temporária usa endpoint UDP exato, rejeita novo stream ID/late-entry enquanto ainda houver frames e libera por EOT ou 1,6 segundo sem frames. O teste `test-tot180-protocol-env.sh` cobre D-STAR, YSF e DMR, limite 179/181 segundos, endpoint alternativo, liberação e timeout de inatividade. O build também executa a regressão existente de DMR TX Pause.

**Estado em 2026-12-08:** build combinado limpo PASS em WartyWallaby; SHA-256 `6dd580b50efd47c84f7ca94d29602b3ac799e655e520c01277e17a79ba65283f`. Teste sintético TOT180 DCS/YSF/DMR e regressão DMR TX Pause PASS (SW/ENV). Binário promovido em PROD; XLXD PID 779305, mesmo SHA-256; XOMBE V13 e normalizador DMR preservados. Backup root-only, restore-to-temp e rollback `--check` PASS. O corte TOT180 em RF real e o soak ainda estão pendentes. O serviço SoftAMBE e o normalizador DMR são externos ao escopo desta mudança e devem permanecer intactos.
