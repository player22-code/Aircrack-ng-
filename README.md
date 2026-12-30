# Aircrack Terminal — Android ARM64

Terminal Linux dedicado ao pacote oficial Aircrack-ng. O aplicativo é construído
sobre Termux v0.118.3 (GPLv3) com PRoot-Distro e Debian 12, sem exigir a instalação
de outro aplicativo Termux. O pacote e suas dependências são baixados no primeiro uso.

## Como obter o APK

No GitHub, abra **Actions → Compilar APK ARM64 → Run workflow**. Também há uma
compilação automática nos pushes à branch main. Se a compilação concluir,
baixe o artefato `Aircrack-Terminal-arm64`, extraia o APK e instale-o no Android.
Abra o app, confirme o download inicial e execute `air-status` para ver o
inventário dos executáveis instalados.

## Como o projeto é montado

O repositório contém todas as alterações e o instalador. O script
`bash scripts/prepare-source.sh` baixa a versão fixada do código-fonte upstream,
confere SHA-256, aplica o patch e copia o instalador para o projeto Android.
É possível abrir a pasta gerada `android/` no Android Studio (JDK 11, SDK 30,
NDK 22.1.7171670) ou rodar `cd android && ./gradlew :app:assembleDebug`.

## Limitações e uso autorizado

O Galaxy A35 sem root e com Wi-Fi interno não tem garantia de acesso ao rádio
em modo monitor ou de injeção de pacotes. PRoot não concede root real no Android.
Inventário de binários instalados não confirma que todas as funções operam.
Use somente seus próprios dados, dispositivos e redes, ou os autorizados.

O ID Android continua com.termux porque o prefixo dos pacotes oficiais está
fixado. Não pode coexistir com o Termux original. Não apague os dados de
uma instalação existente. Target SDK 28 é mantido por compatibilidade com a
arquitetura upstream. A chave de debug do runner pode mudar entre builds.

Os testes locais usam substitutos dos comandos e não são testes em Android.
O workflow é responsável pela compilação real. Consulte TESTES.md.

## Código e licença

- Termux: https://github.com/termux/termux-app/tree/v0.118.3
- PRoot-Distro: https://github.com/termux/proot-distro
- Pacote Debian: https://packages.debian.org/bookworm/aircrack-ng
- Compatibilidade: https://www.aircrack-ng.org/doku.php?id=install_drivers

As alterações e o código reconstruído são disponibilizados sob GPLv3, respeitando
as exceções e licenças do projeto upstream. Veja GPL-3.0.txt. Não há binários gerados
por terceiros desconhecidos neste repositório.
