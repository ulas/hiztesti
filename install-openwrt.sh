#!/bin/sh
# hiztesti — OpenWrt kurulumu (ROUTER üzerinde, root olarak çalıştırın)
#
# Genelde doğrudan değil install.sh üzerinden çağrılır; install.sh sistemin
# OpenWrt olduğunu görünce bu betiği çalıştırır. Doğrudan kullanım:
#
#   wget -qO- https://raw.githubusercontent.com/ulas/hiztesti/main/install-openwrt.sh | sh
#
# Varsayılan OpenWrt'de curl yoktur; kurulum yerleşik uclient-fetch ile başlar.
# İşlemci mimarisi /etc/openwrt_release (DISTRIB_ARCH) ve /proc/cpuinfo'dan
# okunur; Ookla'nın ikili yayınlamadığı çiplerde (MIPS vb.) hiçbir paket
# kurulmadan çıkılır.
#
# Seçenekler (ortam değişkeni):
#   HIZTESTI_RAM=1   Ookla ikilisini flash yerine RAM'e (/tmp) kur
#   REPO=kullanici/depo  REF=dal   Başka depo/daldan kur
set -eu

REPO="${REPO:-ulas/hiztesti}"
REF="${REF:-main}"
RAW="https://raw.githubusercontent.com/$REPO/$REF"

C_SAGE='\033[1;38;2;8;217;214m'; C_GR='\033[38;2;158;158;158m'
C_TAN='\033[1;38;2;255;46;99m';  C_RST='\033[0m'
step() { printf "${C_SAGE}[%s]${C_RST} %s\n" "$1" "$2"; }
note() { printf "${C_GR}    %s${C_RST}\n" "$*"; }
die()  { printf "${C_TAN}✖ HATA:${C_RST} %s\n" "$*" >&2; exit 1; }

printf "\n${C_SAGE}▍${C_RST} hiztesti — OpenWrt kurulumu\n\n"

[ "$(id -u)" -eq 0 ] || die "Root olarak çalıştırın."
[ -f /etc/openwrt_release ] || die "Bu sistem OpenWrt değil (/etc/openwrt_release yok). Linux için: install-linux.sh"

# 0) Sistem ve çip tanıma — paket kurmadan önce
DISTRIB_RELEASE=""; DISTRIB_TARGET=""; DISTRIB_ARCH=""
. /etc/openwrt_release
MODEL=$(cat /tmp/sysinfo/model 2>/dev/null || true)
MACH=$(uname -m)

ookla_arch() { # src/hiztesti ile aynı kural
	case "$DISTRIB_ARCH" in
		aarch64*)                     echo aarch64; return 0 ;;
		x86_64*)                      echo x86_64;  return 0 ;;
		i386*|i486*|i586*|i686*)      echo i386;    return 0 ;;
		arm_*vfpv3*|arm_*vfpv4*|arm_*neon*) echo armhf; return 0 ;;
		arm_*)                        echo armel;   return 0 ;;
		mips*|powerpc*|riscv*|loongarch*|arc_*) return 2 ;;
	esac
	case "$MACH" in
		aarch64|arm64)                echo aarch64 ;;
		x86_64|amd64)                 echo x86_64 ;;
		i386|i486|i586|i686)          echo i386 ;;
		armv7*|armv8l)
			if grep -i '^features' /proc/cpuinfo 2>/dev/null | grep -qE 'vfpv3|vfpv4'; then echo armhf; else echo armel; fi ;;
		armv6*|armv5*|armv4*|arm*)    echo armel ;;
		mips*|ppc*|powerpc*|riscv*|loongarch*) return 2 ;;
		*) return 1 ;;
	esac
}

rc=0; ARCH=$(ookla_arch) || rc=$?
step 0/4 "Sistem: OpenWrt ${DISTRIB_RELEASE:-?} · ${DISTRIB_TARGET:-?}${MODEL:+ · $MODEL}"
note "paket mimarisi: ${DISTRIB_ARCH:-?} · çekirdek: $MACH"
case $rc in
	0) note "Ookla ikilisi: linux-$ARCH" ;;
	2) die "Bu çip (${DISTRIB_ARCH:-$MACH}) için Ookla Speedtest CLI yayınlanmıyor; hiztesti bu cihazda çalışamaz. Hiçbir şey kurulmadı. Desteklenenler: aarch64, x86_64, i386, armhf, armel" ;;
	*) die "Tanınmayan işlemci mimarisi (${DISTRIB_ARCH:-$MACH}). Hiçbir şey kurulmadı." ;;
esac

# Flash durumu: Ookla ikilisi ~6 MB; yer yoksa --setup kendiliğinden RAM'e kurar
FREE_KB=$(df -k /overlay 2>/dev/null | awk 'NR==2 { print $4 }')
[ -n "$FREE_KB" ] || FREE_KB=$(df -k /usr/bin 2>/dev/null | awk 'NR==2 { print $4 }')
if [ -n "$FREE_KB" ]; then
	if [ "${HIZTESTI_RAM:-0}" = 1 ]; then note "kurulum yeri: RAM (/tmp) — HIZTESTI_RAM=1"
	elif [ "$FREE_KB" -lt 8192 ]; then note "flash'ta $((FREE_KB / 1024)) MB boş — ikili büyük olasılıkla RAM'e (/tmp) kurulacak"
	else note "flash'ta $((FREE_KB / 1024)) MB boş"; fi
fi

fetch() { # $1 url  $2 çıktı — uclient-fetch / wget / curl (hangisi varsa)
	if command -v uclient-fetch >/dev/null 2>&1; then
		uclient-fetch -q -O "$2" "$1" 2>/dev/null && return 0
	fi
	if command -v wget >/dev/null 2>&1; then
		wget -q -O "$2" "$1" 2>/dev/null && return 0
	fi
	if command -v curl >/dev/null 2>&1; then
		curl -fsSL "$1" -o "$2" && return 0
	fi
	return 1
}

# 1) Paket yöneticisi: OpenWrt 25.12+ apk, 24.10 ve öncesi opkg
if command -v apk >/dev/null 2>&1; then PM=apk
elif command -v opkg >/dev/null 2>&1; then PM=opkg
else die "apk veya opkg bulunamadı."; fi
step 1/4 "Paket yöneticisi: $PM"

# 2) Bağımlılıklar: curl, ca-bundle, ucode (yalnız eksik olanlar; liste yalnız gerekirse güncellenir)
MISSING=""
command -v curl  >/dev/null 2>&1 || MISSING="$MISSING curl"
command -v ucode >/dev/null 2>&1 || MISSING="$MISSING ucode"
[ -s /etc/ssl/certs/ca-certificates.crt ] || MISSING="$MISSING ca-bundle"

if [ -n "$MISSING" ]; then
	step 2/4 "Paketler kuruluyor:$MISSING"
	if [ "$PM" = apk ]; then
		apk update >/dev/null 2>&1 || die "apk update başarısız (internet bağlantısını kontrol edin)"
		apk add $MISSING >/dev/null 2>&1 || die "Kurulamadı:$MISSING"
	else
		opkg update >/dev/null 2>&1 || die "opkg update başarısız (internet bağlantısını kontrol edin)"
		opkg install $MISSING >/dev/null 2>&1 || die "Kurulamadı:$MISSING"
	fi
else
	step 2/4 "Paketler zaten kurulu (curl, ca-bundle, ucode)"
fi

# 3) hiztesti betiği: klonlanmış klasörden ya da GitHub'dan
step 3/4 "/usr/bin/hiztesti kuruluyor"
SELF_DIR=$(cd "$(dirname "$0")" 2>/dev/null && pwd || true)
TMP=$(mktemp /tmp/hiztesti.XXXXXX)
trap 'rm -f "$TMP"' EXIT INT TERM

if [ -n "$SELF_DIR" ] && [ -f "$SELF_DIR/src/hiztesti" ]; then
	cp "$SELF_DIR/src/hiztesti" "$TMP"
	note "kaynak: $SELF_DIR/src/hiztesti"
else
	fetch "$RAW/src/hiztesti" "$TMP" || die "İndirilemedi: $RAW/src/hiztesti"
	note "kaynak: $RAW/src/hiztesti"
fi

sed -i 's/\r$//' "$TMP"
head -n 1 "$TMP" | grep -q '^#!/bin/sh' || die "İndirilen dosya geçerli bir betik değil (depo/dal adını kontrol edin)"
mv "$TMP" /usr/bin/hiztesti
chmod 755 /usr/bin/hiztesti

# 4) Ookla ikilisi: flash'ta yer varsa /usr/bin, yoksa (ya da HIZTESTI_RAM=1) /tmp
step 4/4 "Ookla Speedtest CLI kuruluyor"
HIZTESTI_RAM="${HIZTESTI_RAM:-0}" /usr/bin/hiztesti --setup || die "Ookla ikilisi kurulamadı"

# Eski sürümün (2.1.0) LuCI "Hız Testi" sayfası kaldırıldı: kalıntısı varsa temizle
OLD_LUCI=0
for f in /usr/share/luci/menu.d/luci-zz-hiztesti.json /usr/share/rpcd/acl.d/luci-app-hiztesti.json \
         /www/luci-static/resources/view/network/hiztesti.js /usr/lib/lua/luci/i18n/hiztesti.tr.lmo; do
	[ -e "$f" ] && rm -f "$f" && OLD_LUCI=1
done
rm -f /tmp/hiztesti-web.json /tmp/hiztesti-web.json.tmp 2>/dev/null || true
if [ "$OLD_LUCI" = 1 ]; then
	rm -f /tmp/luci-indexcache* 2>/dev/null || true
	rm -rf /tmp/luci-modulecache 2>/dev/null || true
	[ -x /etc/init.d/rpcd ] && /etc/init.d/rpcd reload >/dev/null 2>&1 || true
	[ -x /etc/init.d/uhttpd ] && /etc/init.d/uhttpd restart >/dev/null 2>&1 || true
	note "eski LuCI Hız Testi sayfası kaldırıldı (LuCI'den çıkış yapıp yeniden girin)"
fi

printf "\n${C_SAGE}✔${C_RST} Kurulum tamamlandı.\n\n"
printf "    hiztesti            canlı ilerlemeli test\n"
printf "    hiztesti --list     yakındaki sunucular\n"
printf "    hiztesti -s <ID>    belirli sunucuyla test\n"
printf "    hiztesti --json     panel / API için JSON\n"
printf "    hiztesti --help     tüm seçenekler\n"
printf "\n"
