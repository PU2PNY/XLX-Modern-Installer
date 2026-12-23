# Recuperação e rollback

## Princípio
Rollback é parte da mudança, não reação improvisada depois da falha.

## Procedimento mínimo
1. registrar commit/versão anterior;
2. salvar configuração e arquivos afetados;
3. registrar checksums quando aplicável;
4. confirmar que o backup é legível;
5. executar uma mudança por vez;
6. validar health, serviço, dashboard, APIs e protocolos afetados;
7. se regressão grave ocorrer, interromper novas mudanças;
8. restaurar o componente anterior;
9. revalidar baseline;
10. documentar causa e resultado.

## Camadas
- **Código**: reverter commit/PR ou restaurar artefato versionado.
- **Dashboard**: restaurar diretório/configuração previamente salvos.
- **Serviços**: restaurar unit/config conhecida e fazer daemon-reload quando aplicável.
- **Dados**: nunca sobrescrever banco sem cópia consistente e teste de restauração.
- **TLS**: preservar material válido; nunca versionar chaves privadas.
- **XLXD core**: manter binário/configuração anterior disponíveis antes de upgrade.

## Critério de parada
Se a recuperação não puder ser provada, a mudança de alto risco não deve ser promovida para produção.

## Helix / transcoder legado
Antes de trocar ou reiniciar o transcoder de produção:
- registrar PID e hash do binário ativo;
- salvar fonte/binário/unit/configuração atuais;
- confirmar `XLX_HELIX_MODE=off` como fallback inicial;
- validar em ENV o mesmo caminho com Helix ausente;
- testar retorno ao binário legado;
- não reiniciar XLXD como parte do rollback do Helix.

Rollback mínimo da integração Helix: retirar as variáveis Helix/repor `off`, restaurar o binário legado do transcoder e revalidar o fluxo já conhecido. O serviço Helix deve poder parar sem tornar rádios legados incompatíveis.

Evidência ENV 2026-09-30: Helix ausente em `process` manteve a saída bit-idêntica ao modo `off`; apenas a primeira tentativa do stream falhou e o restante do stream permaneceu legado. Isso valida o mecanismo de fallback em ENV, não autoriza troca do transcoder de produção.

### Escopo de validação desta continuação
A correção da deadline é limitada ao adapter experimental; produção conserva
XLXD PID 1093634 e xuvd PID 1107847 na inspeção somente leitura de 2026-09-30.
Hash do ELF ativo xuvd: 4b72dfc7a26697a3e315fba8c8d22435996d8e67c3112e2f343a65b4c6e58069.
Restore de arquivo/binário em laboratório não valida automaticamente restore
de unit/config/serviço nem autoriza troca do processo ativo.
Shadow em produção permanece pendente enquanto seus gates não estiverem
comprovados; process continua bloqueado e PU2PNY-OS não é integrado nesta fase.

### Rollback PROD shadow 2026-10-01
O deploy de produção cria backup local em `/opt/xlx026-backups/HELIX_SHADOW_<timestamp>` e um `ROLLBACK.sh` root-only. O rollback deve parar apenas `xlx-unified-voice.service`, remover o drop-in Helix, restaurar o xuvd legado e unit conhecidos, fazer `daemon-reload`, iniciar novamente o transcoder e então parar o observer. **Não reiniciar XLXD.**

A sequência completa de restore (binário + unit + configuração/drop-in + serviço) foi comprovada em ENV antes da promoção. Em PROD inicial o XLXD manteve PID 1093634; isso não transforma o soak de 24 h em concluído.

## Stereo Tool

A fundação LAB de 2026-10-02 não modifica produção; portanto seu rollback é simplesmente reverter/remover o código experimental da branch. Não existe serviço Stereo Tool ativo, artifact proprietário instalado ou alteração de áudio a restaurar nessa etapa.

Antes de qualquer promoção futura para `SHADOW`, `PROCESS_CANARY` ou `PROCESS`:
- registrar hash/versão do artifact e preset;
- manter artifact/preset anterior instalados e imutáveis;
- salvar unit/config do worker/router/control plane;
- registrar baseline de XLXD/xuvd e PIDs;
- comprovar que `EMERGENCY_BYPASS` independe do worker proprietário;
- testar restore completo em ENV;
- garantir que rollback de Stereo Tool **não reinicia XLXD**;
- manter PCM original disponível mesmo com worker morto.

Rollback futuro de artifact deve trocar somente a geração usada por novos streams e drenar a geração problemática; rollback de preset deve selecionar a revisão anterior para novos PTTs. Artifact/preset problemático é quarantined, não sobrescrito.

Se o fail-open delay-matched, o emergency bypass ou o restore completo não puderem ser demonstrados, `PROCESS` permanece bloqueado.

## TX Turn Guard / anti-ping-pong

Enquanto o recurso estiver somente na branch experimental, rollback é reverter a branch/patch; nenhum runtime de produção foi alterado.

Antes de um futuro canário do XLXD:
- registrar commit/hash do binário XLXD ativo, unit, drop-ins, ambiente e configuração;
- copiar o binário conhecido-bom e todos os arquivos de serviço/configuração afetados para backup root-only;
- validar a cópia de restore em ENV;
- manter o candidato com `XLX_TX_TURN_GUARD` ausente/`0` como bypass funcional;
- provar que remover o drop-in e restaurar o binário anterior retorna exatamente ao comportamento conhecido-bom;
- não usar a IA como mecanismo de rollback e não tornar a API OpenAI dependência do serviço XLXD.

Rollback de produção, se o canário vier a ser autorizado: parar somente o `xlxd` pelo procedimento operacional aprovado, restaurar o binário/unit/env anteriores, executar `daemon-reload` quando necessário, iniciar o serviço e revalidar DMR/YSF/D-Star, Live e interlinks. O monitor consultivo pode ser parado/retirado independentemente porque não participa do caminho de voz.

Qualquer bloqueio indevido de terceira estação, comando legítimo, módulo independente ou regressão de EOT é critério de rollback imediato.

## YSF VW
Desativar a chave impede novos PTTs VW sem interromper o atual. Rollback do núcleo restaura o ELF anterior, configuração privada de hash e arquivos administrativos do backup root-only, seguido de restart apenas do XLXD em janela ociosa. Preservar transcoder/Helix. Testar em ENV baseline → candidato → restauração antes da promoção; não usar o fonte divergente como referência.

A correção do diagnóstico adiciona o arquivo do monitor de saúde ao manifesto privado. Depois de restaurá-lo, reiniciar somente esse monitor para recarregar o código anterior; isso é independente do transcoder/Helix.

## SoftAMBE opcional LAB (issue #92)
O avaliador atual não instala serviço: toda construção acontece em diretório temporário que é eliminado no término, sem rollback de produção nessa fase. Qualquer candidato futuro necessita backup privado do xuvd/XLXD/units/configuração, teste efetivo de restauração em ENV, fallback para o transcoder conhecido-bom e verificação de exclusividade UDP 10100. Nunca reiniciar o XLXD só para testar SoftAMBE.

## SoftAMBE em PROD — rollback comprovado 2026-11-03
Sob autorização explícita, o transcoder SoftAMBE foi promovido sem usar WartyWallaby. Ponto de retorno root-only: \`/opt/xlx026-backups/SOFTAMBE_PRE_SWITCH_20261103_191457Z\`. Verificar antes: \`sudo /opt/xlx026-backups/SOFTAMBE_PRE_SWITCH_20261103_191457Z/ROLLBACK.sh --check\`. Se o operador rejeitar o áudio: \`sudo /opt/xlx026-backups/SOFTAMBE_PRE_SWITCH_20261103_191457Z/ROLLBACK.sh --apply\`.
O script valida a integridade do tar, para/desabilita o novo transcoder, restaura os binários/units/drop-ins xuvd e Helix, habilita Helix/monitor e inicia xuvd; **não reinicia XLXD**. A primeira tentativa de ativação falhou por permissão de pasta, e a restauração de serviços funcionou diretamente em PROD. Isto é teste de retorno do transcoder, não restore completo da VPS em desastre. Não remover a cópia privada nem arquivos legados antes do aceite HW e soak. Conferir \`xlxd\`, \`xlx-unified-voice\`, \`helix-voice-shadow\` e porta 10100 após restore.

### Rollback SoftAMBE efetivado — 2026-11-03 (estado mais recente)
A migração SoftAMBE foi revertida após rejeição do áudio pelo operador. Execução real em PROD: \`/opt/xlx026-backups/SOFTAMBE_PRE_SWITCH_20261103_191457Z/ROLLBACK.sh --check\` e \`--apply\`, com SHA/TAR PASS e recuperação de xuvd+Helix shadow, XLXD sem restart. O script original deixa xuvd iniciado mas disabled; a operação habilitou \`xlx-unified-voice.service\` no boot para preservar áudio após reboot. Estado observado: \`xlx-softambe.service\` inactive/disabled, \`xlx-unified-voice.service\` active/enabled, \`helix-voice-shadow.service\` active/enabled e \`xlxd.service\` active/enabled; xuvd UDP 127.0.0.1:10100. Não reexecutar o rollback indiscriminadamente nem reativar o SoftAMBE sem novo plano. Manter backup root-only e não publicá-lo no GitHub.


## Xombe (2026-11-26)
A recuperação específica do canary v3 e a evidência parcial de restore do AMBED estão em `experimental/xombe/README.md`. Não confundir com restauração integral da VPS. Estado anterior de xuvd ativo é histórico.

## Xombe V4 — rollback
V2 permanece disponível. Para rollback do V4, aguardar ausência de TX, restaurar o drop-in de V2 no backup privado, daemon-reload, reiniciar somente AMBED e verificar PID/hash/ping. Para retornar ao legado xuvd, usar ROLLBACK.sh --check e --apply conforme o README. Não publicar backups privados.

## Referência verificada em 2026-11-27

Use `bash scripts/build-xlxd-recovery.sh NOVO_CHECKOUT` como usuário sem privilégios em Debian 12 para compilar o core de referência. A receita aplica o patch combinado TOT180/Turn Guard e o patch VW sobre a revisão PP5PK documentada. Para uma instalação equivalente, mantenha um backup privado dos parâmetros de compilação da instância, configurações persistentes, dados locais e unidades de serviço. O build com parâmetros genéricos terá hash diferente do binário da instância. Selecione o segundo argumento `xlx026` para reproduzir os parâmetros de compilação documentados da instância. Em Debian 12 no WartyWallaby esse perfil reproduziu o SHA-256 do executável ativo, `3991b040573ff7522af69148c97f768d0b468b716212bf7b8e047fca1c6cc410`.

Para o transcodificador, veja o perfil `xlx026-v9` em [experimental/xombe/README.md](../experimental/xombe/README.md). Verifique o hash antes de considerar um binário para recuperação. Os dois builds independem da instalação e do restart de serviços. Para uma restauração completa, valide CallingHome, administração, Live e fluxos de rádio em VPS isolada antes de voltar ao tráfego público.


## DMR-PAUSE-001 — rollback da pausa DMR

O recurso é habilitado pelo drop-in separado `/etc/systemd/system/xlxd.service.d/dmr-tx-pause.conf`. O drop-in contém `RuntimeDirectory=xlxd-tx-pause` e `Environment=XLX_DMR_TX_PAUSE=1`; não substituir nem remover `tx-turn-wait.conf`.

Antes de qualquer rollback:
- aguardar silêncio em todos os módulos;
- localizar o backup root-only criado antes da promoção, sob `/opt/xlx026-backups/`;
- conferir os hashes do binário e dos arquivos do painel no manifesto.

Procedimento:
1. Copiar o binário anterior para um arquivo temporário no mesmo filesystem de `/xlxd`, preservando proprietário e modo; então substituir `/xlxd/xlxd` com `mv -f` (rename atômico).
2. Restaurar `api/status.php` e `assets/app.js` do backup também por arquivos temporários e rename atômico.
3. Remover somente `dmr-tx-pause.conf`; preservar `tx-turn-wait.conf`.
4. Executar `systemctl daemon-reload` e reiniciar somente `xlxd`, em janela sem TX.
5. Validar módulos A–E, portas UDP, API/status, DMR/YSF/D-STAR e o listener AMBED em `127.0.0.1:10100`. Não reiniciar nem substituir o transcoder como parte deste rollback.

**Importante:** não usar `cp -a BACKUP/xlxd /xlxd/xlxd` diretamente enquanto o ELF estiver em execução; o kernel pode retornar `ETXTBSY`. A cópia temporária seguida de rename evita sobrescrever o inode em uso.

Evidência PROD 2026-12-06: backup e restore-to-temp por hash PASS; o primeiro script de rollback direto não foi aplicado por `ETXTBSY`. O script privado foi corrigido para rename atômico e passou na validação sintática. Restore completo de serviço continua PENDENTE.

## XLXD TOT180 — perfil G3/NAT + XOMBE V13

A promoção de TOT180 substitui somente o executável XLXD. Antes do deploy, registrar o MainPID, caminho do executável, SHA-256, versão/fonte fixada e estado de TX; copiar o executável ativo e a configuração/unit necessárias para backup root-only em `/opt/xlx026-backups/`. Não incluir o backup no Git.

O rollback, se necessário, restaura o executável XLXD anterior e reinicia somente `xlxd.service`, após confirmar ausência de TX ativo. Não reiniciar nem substituir `xlx-softambe.service`, `xlx-dmr-normalizer.service`, `xlx-vu-tap`, Live Core, Live Hub, Nginx/PHP ou dashboard. Após a restauração, comparar o SHA-256 do processo/arquivo, confirmar `xlxd.service` ativo e validar conexão/protocolos. Backup não é considerado comprovado até restore test em laboratório.

O candidato TOT180 fecha somente o stream DV e mantém o cliente online; portanto o rollback não deve alterar a configuração de keepalive nem introduzir desconexão de estação.


### TOT180 — promoção PROD 2026-12-08
- Backup root-only do XLXD anterior: `/opt/xlx026-backups/TOT180_PRE_20261208T141608Z/`.
- SHA-256 anterior: `35a80151e14bf1d38dfdf1b783a4ff352c7c7340ac4ebe5b560d191cc9637cc6`.
- Binário TOT180 ativo: SHA-256 `6dd580b50efd47c84f7ca94d29602b3ac799e655e520c01277e17a79ba65283f`.
- Verificação não destrutiva do backup: `sudo /opt/xlx026-backups/TOT180_PRE_20261208T141608Z/ROLLBACK.sh --check`.
- Rollback, somente após confirmar `active_count=0`: `sudo /opt/xlx026-backups/TOT180_PRE_20261208T141608Z/ROLLBACK.sh --apply`. Restaura apenas `/xlxd/xlxd` e reinicia apenas `xlxd.service`.
- XOMBE V13 e normalizador DMR não fazem parte do rollback TOT180 e não devem ser reiniciados por esse procedimento.
- Deploy/integridade PROD verificados; validação RF do evento de corte permanece pendente.

## Rollback UI-022 — classificação e alerta do VU no box TX

A mudança UI-022 é limitada ao JavaScript do dashboard. Antes de publicar, copiar o `assets/app.js` ativo para diretório root-only sob `/opt/xlx026-backups/`, registrar SHA-256, tamanho e horário e validar a cópia por hash. Não incluir esse backup no GitHub.

Para rollback, restaurar somente o `assets/app.js` anterior por cópia temporária seguida de rename atômico, conferir o SHA-256 restaurado e abrir a página Ao Vivo com recarga forçada. Não reiniciar XLXD, SoftAMBE/AMBED, normalizador DMR, VU Tap, Live Core/Hub, Nginx ou PHP-FPM: esta alteração não modifica nenhum desses serviços.

## Rollback LIVE-028 / UI-031 — dashboard e identidade

A mudança não altera XLXD, transcoder, Helix, áudio, portas ou serviços de rádio. Para rollback, restaurar somente os arquivos do dashboard alterados nesta entrega: dashboard/api/common.php, dashboard/assets/app.js, dashboard/index.php e dashboard/assets/ham-weather-widget.js; remover dashboard/assets/live-gateway-weather-distance-v1.css. Restaurar a partir do backup root-only criado imediatamente antes da publicação, conferir SHA-256 e executar php -l nos arquivos PHP e node --check nos JavaScript. Validar HTTP 200 em /ao-vivo, /api/status.php e /api/digital-lab.php, além da presença do widget apenas no standby. Não reiniciar XLXD, transcoder, Helix, Nginx ou PHP-FPM para uma alteração estática/API do dashboard; só considerar reload de PHP-FPM se houver evidência objetiva de OPcache desatualizado e após rollback testado.

### LIVE-028 / UI-031 — backup e rollback realmente verificados em produção (2026-12-18)

- Backup root-only: `/root/xlx026-live-028-20261218/`.
- Manifesto SHA-256: `b69a60b76fc331b7d8c8629c731c5ad3dd133e6b6a39426f4547b59e3d55b5fa`.
- Cinco arquivos originais copiados e comparados por SHA-256; restore test em diretório temporário passou, incluindo PHP lint e Node syntax dos backups.
- Rollback: restaurar atomicamente os cinco arquivos originais do diretório de backup e remover `assets/live-gateway-weather-distance-v1.css`. Confirmar hashes contra `manifest.json`, executar PHP lint/Node syntax e HTTP 200.
- Não reiniciar XLXD, Nginx, PHP-FPM, Helix, transcoder ou áudio. Se necessário, apenas aguardar a expiração normal do OPcache; reload de PHP-FPM somente com evidência objetiva de cache incorreto e autorização operacional específica.

## Rollback — Ranking: atividade de conexões (UI-033 / DATA-004)

A mudança é limitada a ranking-v2-view.php, xlx026-ranking-v2.py (ou coletor equivalente provisionado pelo instalador) e ao schema aditivo connection_events no SQLite existente. Antes de promover, copiar os arquivos ativos para backup root-only, registrar SHA-256 e validar o restore por cópia. Criar também backup consistente do SQLite por Connection.backup(), incluindo WAL.

Se houver regressão, restaurar atomicamente somente a view e o coletor anteriores, conferir hashes e validar /ranking e /api/ranking-v2.php. O coletor antigo ignora a tabela aditiva; não apagar connection_events, não recriar o banco e não restaurar a tabela TX a partir de uma cópia desatualizada. O timer existente continua atualizando o Ranking; não reiniciar XLXD, Nginx ou PHP-FPM por alteração de view/JSON. Validar que as métricas TX anteriores continuam idênticas e que o JSON volta ao formato anterior.

### Evidência do deploy PROD — 2026-12-22

- Backup root-only: /opt/xlx026-backups/RANKING_CONNECTIONS_20261222T174553-0300/.
- SHA-256 baseline da view: 81ae6ef8f9ece7a69ec554d85482575a213446104f0eadd5fcba07d3a55dcb51; do coletor: df617f0ec02111028abb6c4f3f0fe2786b662763e8e714492e94ea23283eb293.
- SQLite foi copiado por Connection.backup(), incluindo WAL; backup e restore-to-temp foram verificados. Não usar o snapshot pré-deploy para restaurar o banco depois que novas estatísticas estiverem sendo gravadas.
- Rollback privado preparado em ROLLBACK.py; --check passou. O script confere os hashes implantados e do backup, restaura atomicamente somente view e coletor e preserva o SQLite/JSON atuais. Não reinicia serviços.
- Hashes PROD: view e012404ebf8c3c6f05a7780e9e4b69180ea1c88d5cfffa3c03bf0c9aef42ed6b; coletor 5048a3cd3456960dcb6223d1bb93d6539e80dd6b7ddea4d3afe0a49a1b4f722b.
- O arquivo de produção exato foi versionado em production/xlx026/ranking-v2-view.php e production/xlx026/xlx026-ranking-v2.py. O overlay não substitui a variante genérica do instalador.

## CORE-007 — experimental XLXD jitter RTT patch

This patch is **not deployed**. No production rollback is currently required. The active `/xlxd/xlxd` executable and its retained backup have matching SHA-256; preserve both unchanged while source provenance is investigated.

If a future, separately authorized promotion is approved, first record the active PID, executable hash, source commit, compiler/build flags, service unit and configuration hashes. Create a root-only backup of the executable and all files required to reproduce its build; verify the backup by restoring to a separate temporary path and comparing hashes. Build only from the reconciled source revision in staging, run protocol/concurrency/soak tests, then prepare an atomic executable replacement and a rollback command that restores the exact prior binary. Because XLXD must be restarted to load a replacement executable, coordinate a maintenance window and verify D-STAR, DMR, YSF, dashboard and AMBEd after restart. Do not use the experimental candidate while any provenance or rollback gate is unresolved.


### CORE-007 — verificação de continuidade (2026-12-23)

A cópia de backup `/opt/xlx026-backups/DMR_AUTH_INTEGRATION_20261221_o44dilr6/xlxd` tem o mesmo SHA-256 e Build ID do executável ativo. Isso protege o retorno ao binário atual, mas não identifica sua fonte exata. Os outros binários preservados de 07/12 e o candidato de 21/12 não correspondem ao ativo.

A execução manual de `tests/run-all.sh` excedeu 180 segundos; não registrar como PASS nem FAIL. Os workflows CI concluídos e os testes focados estão discriminados no TEST-076. O estado de produção não foi alterado.


### Component provenance reconciliation (2026-12-23)

- Compared the complete demangled disassembly of the active `/xlxd/xlxd` against a clean unpatched build of `ik4nzd/XLXD-2.6.0@a79a3bf8d883bd35911a34648d71e6980726b4e8`.
- All 30 `CCodecStream::*` methods match exactly after normalizing relocation addresses (30/30 identical). In particular, `CCodecStream::Task()` has 997 identical normalized instructions and retains the shared-timer RTT path.
- This reconciles the source basis for the class touched by the patch. It does **not** reconcile the entire XLXD executable: the whole binaries differ in many other protocol, DMR and stream functions, and the active build's complete source/flags remain unavailable.
- Do not replace the complete production executable with the lab build from upstream a79; doing so would risk reverting unrelated DMR/YSF, stream and protocol changes. A production-safe promotion still requires recovering/reconstructing the exact full source/build for the active executable, or a separately reviewed method to integrate the class change without replacing unrelated code.


### CORE-007 — build recipe result

The corrected patch now has a final newline and passes `git apply --check`. The documented build script was run from a fresh PR-branch clone as an unprivileged user; patch application, focused test and full compile all passed. No installation or service restart occurred. The full production binary must not be replaced by this candidate because unrelated functions differ from the active executable.


### CORE-007 — atualização de backup e proveniência (2026-12-23)

O binário ativo `/xlxd/xlxd` (`87b46acb...`) coincide com o backup `/opt/xlx026-backups/DMR_AUTH_INTEGRATION_20261221_o44dilr6/xlxd`. O backup `/opt/xlx026-backups/DMR_TA_TX_20261221_mtwc2_y1/xlxd` (`786269c7...`) é o baseline imediatamente anterior ao Talker Alias; comparação de disassembly identifica somente cinco funções alteradas por essa implementação. Preserve os dois arquivos.

A árvore de fonte disponível em `/usr/src/xlxd` não reconstrói esse baseline: é a79 com duas alterações locais e o build + RTT patch produziu `eed091c3...`. Não use esse binário. O baseline 786269 também difere materialmente de build limpo a79; a fonte/receita exata continua pendente.

A execução manual da suíte completa foi interrompida após 224,33 s para reduzir contenção de CPU no VPS ativo; o resultado é INCOMPLETO. Nenhum serviço foi reiniciado nem binário/configuração de produção foi alterado. Para qualquer promoção futura, recuperar a fonte exata do baseline, preparar build/testes em staging separado, validar D-STAR/DMR/YSF e testar rollback restaurando o binário ativo 87b46 com hash conferido.


### CORE-007 — resultado atualizado de recuperação (2026-12-23)

O candidato RTT de laboratório 425ec0a3... compila e passa no teste focado, mas não pode substituir o binário ativo. Os builds reconstruídos 113cc5e9... e 8f68959a... não reproduzem os hashes de produção 786269c7... e 87b46acb.... Quatro funções YSF VW e um construtor DMR TA divergem. A produção continua no hash 87b46acb...; o backup retido tem hash idêntico.

Não há rollback a executar porque nada foi implantado. Não usar WartyWallaby como staging: ele também executa XLXD ativo. A promoção exige recuperar a fonte exata, staging independente, testes D-STAR/DMR/YSF e áudio real, soak, backup com restore testado e rollback.
