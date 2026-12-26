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

## Rollback UI-022 — classificação e alerta do VU no box TX



## Rollback LIVE-028 / UI-031 — dashboard e identidade


## Rollback — Ranking: atividade de conexões (UI-033 / DATA-004)

A mudança é limitada a ranking-v2-view.php, xlx026-ranking-v2.py (ou coletor equivalente provisionado pelo instalador) e ao schema aditivo connection_events no SQLite existente. Antes de promover, copiar os arquivos ativos para backup root-only, registrar SHA-256 e validar o restore por cópia. Criar também backup consistente do SQLite por Connection.backup(), incluindo WAL.

Se houver regressão, restaurar atomicamente somente a view e o coletor anteriores, conferir hashes e validar /ranking e /api/ranking-v2.php. O coletor antigo ignora a tabela aditiva; não apagar connection_events, não recriar o banco e não restaurar a tabela TX a partir de uma cópia desatualizada. O timer existente continua atualizando o Ranking; não reiniciar XLXD, Nginx ou PHP-FPM por alteração de view/JSON. Validar que as métricas TX anteriores continuam idênticas e que o JSON volta ao formato anterior.
