# XOMBE — histórico de versões e runtime XLX026

**Runtime atual em 2026-12-07:** XOMBE V13 noise-gate ativo no XLX026. O bloco V4 abaixo registra a aprovação histórica de 2026-11-26 e não descreve o binário atualmente ativo. O perfil de produção XLXD/V13 e a receita combinada estão documentados mais abaixo.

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


## Runtime atual e recuperação da regressão — 2026-12-07

A recompilação XLXD para pausa YSF usou o checkout base sem reaplicar o patch V13; o executável enviou AMBEDOS de 19 bytes e o XOMBE V13 recusou a abertura. A correção foi feita no XLXD, sem rebuild/restart do XOMBE.

### Build obrigatório para produção

```bash
bash experimental/xombe/build-xlxd-g3-nat-v13-combined.sh /tmp/xlxd-g3-nat-v13-combined
```

A receita aplica o patch G3-NAT/V13, DMR TX pause e YSF keep-link pause, fixa cinco módulos/nove protocolos, mantém M17/NXDN/P25 desativados e executa o teste de handshake. O teste exige 17 bytes para AMBE+↔AMBE+2 e confirma que o formato multi-codec de 19 bytes só é usado condicionalmente.

### Evidência PROD 2026-12-07

- XLXD anterior: SHA-256 `0d69b85fd4f91b641c8f9c913ace56ccd0e39d74ee9afb150a0fd1dd58a0b76a` (formato 19 bytes, incompatível).
- XLXD corrigido: SHA-256 `35a80151e14bf1d38dfdf1b783a4ff352c7c7340ac4ebe5b560d191cc9637cc6`.
- XOMBE V13 noise-gate: PID `2356478`, SHA-256 `5675b6c11264b9c1edc5c58097f88acce2c8935f0e956ae4a302a060e2975f48`; não foi reiniciado nem substituído.
- XLXD iniciou com 13/13 portas UDP esperadas e `Transcoder connected at 127.0.0.1`; streams YSF e DMR abriram AMBED em portas dinâmicas 10188–10195. API: snapshot de 101 conexões (51 DMR, 31 YSF, 18 D-STAR/DCS, 1 DP).
- SW: C++ handshake 17/19 bytes PASS; DMR reflector admission/pause PASS. DMR TX pause e YSF keep-link pause estão no binário final.
- HW: escuta de áudio cruzado em rádios reais continua pendente. Não converter negociação AMBED/abertura de stream em prova de qualidade auditiva.

O hash XOMBE V13 acima difere do hash histórico citado na seção de 2026-11-30; a divergência foi registrada e não foi presumida como resolvida. Backup root-only e fallback foram mantidos somente no host de produção, nunca no Git.


### DMR pause regression test isolation

The DMR reflector test writes the hard-coded runtime state path `/run/xlxd-tx-pause`. Never run it directly on a production host or against the live XLXD runtime. In a disposable LAB checkout, isolate that path in a private mount namespace:

```bash
sudo unshare --mount --propagation private bash -c '
  set -Eeuo pipefail
  mkdir -p /run/xlxd-tx-pause
  state="$(mktemp -d)"
  chmod 0777 "$state"
  mount --bind "$state" /run/xlxd-tx-pause
  runuser -u nobody -- bash experimental/dmr-tx-pause/test-reflector.sh /tmp/xlxd-g3-nat-v13-combined
'
```

The command tests only the disposable checkout and private temporary directory. It must not be run on the active XLX026 production service.
