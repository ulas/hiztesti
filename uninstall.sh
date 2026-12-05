#!/bin/sh
# hiztesti — kaldırma (OpenWrt ya da Linux'u kendisi tanır)
#
#   OpenWrt (curl yok, yerleşik wget/uclient-fetch):
#     wget -qO- https://raw.githubusercontent.com/ulas/hiztesti/main/uninstall.sh | sh
#   Linux:
#     curl -fsSL https://raw.githubusercontent.com/ulas/hiztesti/main/uninstall.sh | sudo sh
#
# Sistemi tanır ve uygun betiği çalıştırır:
#   /etc/openwrt_release varsa → uninstall-openwrt.sh, yoksa → uninstall-linux.sh
# Ortam değişkenleri (REPO, REF, HIZTESTI_RAM) alt betiğe aynen geçer.
set -eu

REPO="${REPO:-ulas/hiztesti}"
REF="${REF:-main}"
RAW="https://raw.githubusercontent.com/$REPO/$REF"
export REPO REF

die() { printf '\033[1;38;2;255;46;99m✖ HATA:\033[0m %s\n' "$*" >&2; exit 1; }

if [ -f /etc/openwrt_release ]; then
	TARGET=uninstall-openwrt.sh
elif [ "$(uname -s)" = Linux ]; then
	TARGET=uninstall-linux.sh
else
	die "Desteklenmeyen işletim sistemi: $(uname -s) (yalnız OpenWrt ve Linux)"
fi

# Klonlanmış klasörden çalıştırılıyorsa yerel kopya, değilse GitHub
SELF_DIR=$(cd "$(dirname "$0")" 2>/dev/null && pwd || true)
if [ -n "$SELF_DIR" ] && [ -f "$SELF_DIR/$TARGET" ]; then
	exec sh "$SELF_DIR/$TARGET"
fi

TMP=$(mktemp "${TMPDIR:-/tmp}/hiztesti-uninstall.XXXXXX")
trap 'rm -f "$TMP"' EXIT INT TERM
if command -v uclient-fetch >/dev/null 2>&1 && uclient-fetch -q -O "$TMP" "$RAW/$TARGET" 2>/dev/null; then :
elif command -v curl >/dev/null 2>&1 && curl -fsSL "$RAW/$TARGET" -o "$TMP"; then :
elif command -v wget >/dev/null 2>&1 && wget -q -O "$TMP" "$RAW/$TARGET" 2>/dev/null; then :
else die "İndirilemedi: $RAW/$TARGET (internet bağlantısını kontrol edin)"; fi
sed -i 's/\r$//' "$TMP"
head -n 1 "$TMP" | grep -q '^#!/bin/sh' || die "İndirilen dosya geçerli bir betik değil (depo/dal adını kontrol edin)"
sh "$TMP"
