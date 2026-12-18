# Pausa de transmissão após reconexões DMR

Requer o perfil G3/XOMBE V13 descrito em ../xombe/README.md. Em um checkout novo, execute o build de referência com build-xlxd-g3-nat-v13.sh e verifique o SHA do executável contra a implantação alvo. Aplique core.patch com git apply, copie txpause.h para src/ e faça make clean antes da compilação completa em src/ (o cliente DMR muda de tamanho). Compile test.cpp com C++11 e execute o teste e test-reflector.sh CHECKOUT em laboratório isolado com loopback ativo. O teste de publicação requer /run/xlxd-tx-pause gravável dentro do laboratório.

A opção XLX_DMR_TX_PAUSE=1 habilita a regra. O serviço precisa de RuntimeDirectory=xlxd-tx-pause, além de quaisquer diretórios existentes. O diretório precisa ser legível pelo PHP. O painel recebe os prazos pela consulta de status já existente. O relógio usa a data HTTP do servidor. O estado é volátil e expira automaticamente. A proteção nativa de loops continua para os demais eventos. Reiniciar o XLXD encerra as sessões atuais.

Rollback: restaurar o executável e os dois arquivos do painel copiados antes da mudança, retirar somente o drop-in desta regra, executar daemon-reload e reiniciar o XLXD em janela de manutenção. Verificar módulos e protocolos, listeners UDP, conexão com o transcoder, status HTTP e o primeiro câmbio real.


## Ativação em produção e recuperação segura

A regra é opt-in. Para ativá-la, use um drop-in **separado** em `/etc/systemd/system/xlxd.service.d/dmr-tx-pause.conf`:

```ini
[Service]
RuntimeDirectory=xlxd-tx-pause
Environment=XLX_DMR_TX_PAUSE=1
```

Não sobrescreva `tx-turn-wait.conf`; o XLXD precisa manter os diretórios de runtime já existentes. O PHP-FPM precisa conseguir ler `/run/xlxd-tx-pause/active`, por isso o diretório deve ser criado pelo systemd com modo legível pelo usuário do painel (no XLX026, `0755`).

Antes do restart: backup root-only do ELF, unit/drop-ins e dos dois arquivos de painel; validar hashes; PHP lint e JavaScript syntax check; confirmar silêncio em todos os módulos. O restart encerra as sessões atuais. Depois, verificar `XLX_DMR_TX_PAUSE=1` no ambiente do processo, diretório de runtime, listeners UDP, API `dmr_tx_pauses` e o transcoder em `127.0.0.1:10100`. A URL do `app.js` usa `asset_version()` por `filemtime`, portanto a alteração do arquivo atualiza a chave de cache do navegador.

Rollback: restaurar o ELF por cópia temporária no mesmo filesystem e substituição atômica com `mv -f`; nunca copiar diretamente sobre `/xlxd/xlxd` em execução (`ETXTBSY`). Restaurar os dois arquivos do painel pelo mesmo padrão, remover somente o drop-in DMR, preservar o drop-in do TX Turn Guard, executar `daemon-reload` e reiniciar somente XLXD após silêncio. Não reiniciar o AMBED/transcoder.

Em 2026-12-06, PR #127 foi ativada no PROD: candidato SHA-256 `b8a06ee58b7aaa53a7f274f38daadad8187b21656216e2b30a9c2544c4012e19`; a verificação estabilizada confirmou 13/13 portas UDP, API HTTP 200 e módulos A–E sem TX. O painel publicou `dmr_tx_pauses={}` durante a validação porque nenhum evento real de pausa ocorreu. O teste de rádio real permanece pendente; não classificar SW/ENV como HW.
