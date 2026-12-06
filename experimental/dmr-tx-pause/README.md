# Pausa de transmissão após reconexões DMR

Requer o perfil G3/XOMBE V13 descrito em ../xombe/README.md. Em um checkout novo, execute o build de referência com build-xlxd-g3-nat-v13.sh e verifique o SHA do executável contra a implantação alvo. Aplique core.patch com git apply, copie txpause.h para src/ e faça make clean antes da compilação completa em src/ (o cliente DMR muda de tamanho). Compile test.cpp com C++11 e execute o teste e test-reflector.sh CHECKOUT em laboratório isolado com loopback ativo. O teste de publicação requer /run/xlxd-tx-pause gravável dentro do laboratório.

A opção XLX_DMR_TX_PAUSE=1 habilita a regra. O serviço precisa de RuntimeDirectory=xlxd-tx-pause, além de quaisquer diretórios existentes. O diretório precisa ser legível pelo PHP. O painel recebe os prazos pela consulta de status já existente. O relógio usa a data HTTP do servidor. O estado é volátil e expira automaticamente. A proteção nativa de loops continua para os demais eventos. Reiniciar o XLXD encerra as sessões atuais.

Rollback: restaurar o executável e os dois arquivos do painel copiados antes da mudança, retirar somente o drop-in desta regra, executar daemon-reload e reiniciar o XLXD em janela de manutenção. Verificar módulos e protocolos, listeners UDP, conexão com o transcoder, status HTTP e o primeiro câmbio real.
