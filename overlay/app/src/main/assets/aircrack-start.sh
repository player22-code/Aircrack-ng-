#!/data/data/com.termux/files/usr/bin/bash
# Aircrack Terminal bootstrap. Runs as the Android application UID, never as root.
# Installs only the Aircrack-ng suite in a minimal Debian environment.
set -u
export PATH="$PREFIX/bin:$PATH"
export LANG=C.UTF-8
CONTAINER=aircrack-lab
STATE="$HOME/.aircrack-terminal"
mkdir -p "$STATE" || exit 1
GUEST_SETUP='
set -eu
export DEBIAN_FRONTEND=noninteractive
apt-get update
apt-get install -y aircrack-ng
apt-get clean
'
say() { printf '\n\033[1;36m%s\033[0m\n' "$*"; }
error() { printf '\n\033[1;31m%s\033[0m\n' "$*" >&2; }
# Check the real package state; a marker alone is not sufficient.
package_ready() {
    command -v proot-distro >/dev/null 2>&1 &&
    proot-distro login "$CONTAINER" -- /bin/sh -c 'dpkg-query -s aircrack-ng 2>/dev/null | grep -qx "Status: install ok installed"' </dev/null >/dev/null 2>&1
}
container_ready() {
    command -v proot-distro >/dev/null 2>&1 &&
    proot-distro login "$CONTAINER" -- /bin/true </dev/null >/dev/null 2>&1
}
cleanup() {
    if [ -f "$STATE/setup.pid" ]; then
        read -r owner < "$STATE/setup.pid" || owner=
        [ "$owner" != "$$" ] || rm -f "$STATE/setup.pid"
    fi
}
setup() {
    if [ -f "$STATE/setup.pid" ]; then
        read -r pid < "$STATE/setup.pid" || pid=
        if [ -n "$pid" ] && kill -0 "$pid" 2>/dev/null; then
            error "Outra sessão está instalando a suíte. Aguarde ou feche essa sessão."
            return 1
        fi
    fi
    # noclobber prevents two sessions from acquiring the same installer lock.
    [ ! -f "$STATE/setup.pid" ] || rm -f "$STATE/setup.pid"
    (set -o noclobber; printf '%s\n' "$$" > "$STATE/setup.pid") 2>/dev/null || {
        error "Outra sessão iniciou a configuração."
        return 1
    }
    trap cleanup EXIT
    trap 'exit 130' INT TERM
    say "1/3 • Preparando ambiente Linux"
    if ! command -v proot-distro >/dev/null 2>&1; then
        apt-get update || return 1
        apt-get -y -o Dpkg::Options::=--force-confold upgrade || return 1
        apt-get -y install proot-distro || return 1
    fi
    say "2/3 • Configurando Debian"
    if ! container_ready; then
        # PRoot-Distro 5 uses official OCI images. Never delete or overwrite a container.
        # Older versions accept the built-in Debian alias instead.
        if proot-distro install --help 2>&1 | grep -q -- '--name'; then
            proot-distro install debian:12-slim --name "$CONTAINER" || return 1
        else
            proot-distro install --override-alias "$CONTAINER" debian || return 1
        fi
    fi
    say "3/3 • Instalando Aircrack-ng completo (pacote oficial Debian)"
    proot-distro login "$CONTAINER" -- /bin/sh -c "$GUEST_SETUP" || return 1
    package_ready || return 1
    cleanup
    trap - EXIT INT TERM
    return 0
}
guest_shell() {
    # Guest script is supplied on stdin. It contains no network attack commands.
    proot-distro login "$CONTAINER" -- /bin/sh -c '
set -eu
mkdir -p /root /usr/local/bin
cat > /usr/local/bin/air-status <<'"'"'EOF'"'"'
#!/bin/sh
echo "AIRCRACK TERMINAL | Inventário da suíte"
dpkg-query -W aircrack-ng
echo "Arquitetura: $(dpkg --print-architecture)"
echo
for n in aircrack-ng airdecap-ng airdecloak-ng airolib-ng besside-ng-crawler buddy-ng ivstools kstats makeivs-ng packetforge-ng wpaclean airbase-ng aireplay-ng airmon-ng airodump-ng airodump-ng-oui-update airserv-ng airtun-ng airventriloquist-ng besside-ng easside-ng tkiptun-ng wesside-ng; do
  if command -v "$n" >/dev/null 2>&1; then
    printf "OK       %s\n" "$n"
  else
    printf "AUSENTE  %s\n" "$n"
  fi
done
printf "\nDisponibilidade dos executáveis não comprova acesso ao rádio Wi-Fi.\n"
printf "PRoot não concede root real: modo monitor e injeção não estão garantidos.\n"
EOF
chmod 755 /usr/local/bin/air-status
if [ ! -e /root/.aircrack-terminal-init ]; then
  cat >> /root/.bashrc <<'"'"'EOF'"'"'

# Aircrack Terminal prompt (PRoot virtual user, not Android root)
export PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin
PS1="\[\033[1;36m\]aircrack\[\033[0m\]:\w\$ "
EOF
  touch /root/.aircrack-terminal-init
fi
' || return 1
    say "Pronto | Aircrack Terminal"
    printf 'Digite air-status para conferir o pacote e seus executáveis.\n'
    printf 'Use somente arquivos e redes próprios ou autorizados.\n'
    printf 'O ambiente PRoot não concede acesso root ao Android.\n\n'
    exec proot-distro login "$CONTAINER"
}
printf '\033[1;36mAIRCRACK TERMINAL\033[0m\n'
printf 'Ambiente Linux dedicado • ARM64 • Sem root real\n'
while ! package_ready; do
    printf '\nA primeira configuração precisa de internet e espaço livre (reserve 1–2 GB).\n'
    printf 'Será baixado Debian e o pacote oficial Aircrack-ng, com dependências.\n'
    printf 'Instalar agora? [s/N] '
    IFS= read -r answer || exit 0
    case "$answer" in s|S|sim|SIM) ;; *) exit 0 ;; esac
    if ! setup; then
        cleanup
        trap - EXIT INT TERM
        error "Configuração incompleta. Confira a conexão e abra uma nova sessão para tentar de novo."
        printf 'Pressione Enter para tentar novamente, ou Ctrl+C para sair: '
        IFS= read -r _ || exit 1
    fi
done
guest_shell
