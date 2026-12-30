# Validação desta entrega

Executado no ambiente de preparação (Linux x86_64):

- Verificação de sintaxe Bash do instalador e do script de compilação: passou.
- Teste de recusa da instalação inicial com substitutos de PRoot: passou.
- Teste simulado de instalação, criação do contêiner, configuração e abertura: passou.
- Teste simulado de reabertura sem reinstalar o pacote: passou.
- Análise do YAML do workflow e presença do Gradle Wrapper / licenças: passou.

Os testes simulam os comandos PRoot; não executam Aircrack-ng, não comprovam
compatibilidade de rádio, não testam a Activity no Android e não substituem uma
compilação real. O ambiente usado para preparar os arquivos não tinha Android SDK,
NDK nem o JDK 11 solicitado pelo build upstream. A tarefa de compilação foi deixada
no workflow para execução no GitHub ou no computador, mas não foi executada aqui.

Teste futuro no telefone:
1. Gerar e instalar o APK ARM64.
2. Abrir e confirmar a primeira configuração com internet.
3. Conferir o relatório air-status, a versão instalada e a ajuda do Aircrack-ng.
4. Fechar/reabrir e verificar que a instalação foi preservada.
5. Validar somente análise de capturas próprias ou autorizadas. Não confundir
   inventário de executáveis com permissão de acesso a dispositivos Wi-Fi.
