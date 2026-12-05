#!/bin/sh
# hiztesti — Linux'tan kaldırma (root ya da sudo ile çalıştırın)
#
#   curl -fsSL https://raw.githubusercontent.com/ulas/hiztesti/main/uninstall.sh | sudo sh
#
# Yalnız bu aracın dosyalarını siler. python3, ca-certificates ve curl
# sistem paketlerine dokunmaz (başka araçlar da kullanıyor olabilir).

C_SAGE='\033[1;38;2;8;217;214m'; C_GR='\033[38;2;158;158;158m'; C_RST='\033[0m'

printf "\n${C_SAGE}▍${C_RST} hiztesti — Linux'tan kaldırılıyor\n\n"

if [ "$(id -u)" -ne 0 ]; then
	echo "HATA: Root yetkisi gerekli (sudo sh uninstall-linux.sh)." >&2
	exit 1
fi

SPEEDTEST_BIN="/usr/local/lib/hiztesti/speedtest"
[ -f /etc/hiztesti.conf ] && . /etc/hiztesti.conf

# Süren testi durdur
LOCK="${TMPDIR:-/tmp}/hiztesti.lock"
if [ -d "$LOCK" ]; then
	PID=$(cat "$LOCK/pid" 2>/dev/null || true)
	[ -n "$PID" ] && kill "$PID" 2>/dev/null && printf "${C_GR}    süren test durduruldu (PID %s)${C_RST}\n" "$PID"
	rm -rf "$LOCK"
fi
pkill -f "^$SPEEDTEST_BIN" 2>/dev/null || true

for f in /usr/local/bin/hiztesti /etc/hiztesti.conf; do
	[ -e "$f" ] && rm -f "$f" && printf "${C_GR}    - %s${C_RST}\n" "$f"
done
[ -d /usr/local/lib/hiztesti ] && rm -rf /usr/local/lib/hiztesti && printf "${C_GR}    - /usr/local/lib/hiztesti${C_RST}\n"

# Ookla lisans / GDPR onay önbelleği (root ve sudo ile çağıran kullanıcı)
SUDO_HOME=""
[ -n "${SUDO_USER:-}" ] && SUDO_HOME=$(getent passwd "$SUDO_USER" 2>/dev/null | cut -d: -f6)
for h in /root "$SUDO_HOME"; do
	[ -n "$h" ] && [ -d "$h/.config/ookla" ] && rm -rf "$h/.config/ookla" && printf "${C_GR}    - %s/.config/ookla${C_RST}\n" "$h"
done

printf "\n${C_SAGE}✔${C_RST} Kaldırıldı. (python3, ca-certificates ve curl paketleri yerinde bırakıldı.)\n\n"
