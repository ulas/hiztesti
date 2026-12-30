#!/bin/sh
# hiztesti — Linux kurulumu (root ya da sudo ile çalıştırın)
#
# Genelde doğrudan değil install.sh üzerinden çağrılır; install.sh sistemin
# OpenWrt olmadığını görünce bu betiği çalıştırır. Doğrudan kullanım:
#
#   curl -fsSL https://raw.githubusercontent.com/ulas/hiztesti/main/install-linux.sh | sudo sh
#
# Dağıtım /etc/os-release'ten tanınır:
#   Debian / Ubuntu / Raspberry Pi OS → apt     Fedora / RHEL / Rocky / Alma → dnf (yum)
#   Alpine → apk                                 Arch / Manjaro / EndeavourOS → pacman
#   Gentoo / Funtoo / Calculate → emerge
# Yalnız eksik paketler (python3, ca-certificates, curl) kurulur.
# İşlemci mimarisi uname -m ve /proc/cpuinfo'dan okunur; Ookla'nın ikili
# yayınlamadığı çiplerde hiçbir paket kurulmadan çıkılır.
#
# Kurulan dosyalar:
#   /usr/local/bin/hiztesti              komut (python3)
#   /usr/local/lib/hiztesti/speedtest    Ookla Speedtest CLI ikilisi
#   /etc/hiztesti.conf                   yapılandırma
#
# Seçenekler (ortam değişkeni):  REPO=kullanici/depo  REF=dal
set -eu

REPO="${REPO:-ulas/hiztesti}"
REF="${REF:-main}"
RAW="https://raw.githubusercontent.com/$REPO/$REF"

C_SAGE='\033[1;38;2;8;217;214m'; C_GR='\033[38;2;158;158;158m'
C_TAN='\033[1;38;2;255;46;99m';  C_RST='\033[0m'
step() { printf "${C_SAGE}[%s]${C_RST} %s\n" "$1" "$2"; }
note() { printf "${C_GR}    %s${C_RST}\n" "$*"; }
die()  { printf "${C_TAN}✖ HATA:${C_RST} %s\n" "$*" >&2; exit 1; }

printf "\n${C_SAGE}▍${C_RST} hiztesti — Linux kurulumu\n\n"

[ "$(uname -s)" = Linux ] || die "Bu betik yalnız Linux içindir."
[ -f /etc/openwrt_release ] && die "Bu sistem OpenWrt. OpenWrt için: install-openwrt.sh (ya da install.sh)"
[ "$(id -u)" -eq 0 ] || die "Root yetkisi gerekli: curl -fsSL $RAW/install-linux.sh | sudo sh"

fetch() { # $1 url  $2 çıktı
	if command -v curl >/dev/null 2>&1; then curl -fsSL "$1" -o "$2" && return 0; fi
	if command -v wget >/dev/null 2>&1; then wget -q -O "$2" "$1" && return 0; fi
	return 1
}

# 0) Dağıtım ve çip tanıma — paket kurmadan önce
ID=""; ID_LIKE=""; PRETTY_NAME=""
OS_RELEASE="${HZ_OS_RELEASE:-/etc/os-release}"
[ -f "$OS_RELEASE" ] && . "$OS_RELEASE"
MACH=$(uname -m)

ookla_arch() { # src/hiztesti-linux ile aynı kural
	case "$MACH" in
		aarch64|arm64)                echo aarch64 ;;
		x86_64|amd64)                 echo x86_64 ;;
		i386|i486|i586|i686)          echo i386 ;;
		armv7*|armv8l)
			if grep -i '^features' /proc/cpuinfo 2>/dev/null | grep -qE 'vfpv3|vfpv4'; then echo armhf; else echo armel; fi ;;
		armv6*|armv5*|armv4*|arm*)    echo armel ;;
		mips*|ppc*|powerpc*|riscv*|loongarch*|s390*|sparc*) return 2 ;;
		*) return 1 ;;
	esac
}

rc=0; ARCH=$(ookla_arch) || rc=$?
step 0/4 "Sistem: ${PRETTY_NAME:-${ID:-bilinmeyen Linux}} · $MACH"
case $rc in
	0) note "Ookla ikilisi: linux-$ARCH" ;;
	2) die "Bu çip ($MACH) için Ookla Speedtest CLI yayınlanmıyor; hiztesti bu sistemde çalışamaz. Hiçbir şey kurulmadı. Desteklenenler: aarch64, x86_64, i386, armhf, armel" ;;
	*) die "Tanınmayan işlemci mimarisi ($MACH). Hiçbir şey kurulmadı." ;;
esac

# 1) Paket yöneticisi: önce os-release kimliği, sonra mevcut komut
PM=""
for id in $ID $ID_LIKE; do
	case "$id" in
		debian|ubuntu|raspbian|linuxmint|pop|elementary|kali|neon|zorin) PM=apt ;;
		fedora|rhel|centos|rocky|almalinux|ol|amzn) PM=dnf ;;
		alpine|postmarketos) PM=apk ;;
		arch|manjaro|endeavouros|garuda|artix|cachyos) PM=pacman ;;
		gentoo|funtoo|calculate) PM=emerge ;;
	esac
	[ -n "$PM" ] && break
done
if [ -z "$PM" ]; then
	for c in apt-get dnf yum apk pacman emerge; do
		command -v "$c" >/dev/null 2>&1 || continue
		case "$c" in apt-get) PM=apt ;; yum) PM=dnf ;; *) PM=$c ;; esac
		break
	done
fi
[ "$PM" = dnf ] && ! command -v dnf >/dev/null 2>&1 && command -v yum >/dev/null 2>&1 && PM=yum
[ -n "$PM" ] && step 1/4 "Paket yöneticisi: $PM" || step 1/4 "Paket yöneticisi tanınmadı — yalnız mevcut araçlar kullanılacak"

# 2) Bağımlılıklar: python3 (≥3.6), ca-certificates, curl — yalnız eksik olanlar
has_ca() {
	for f in /etc/ssl/certs/ca-certificates.crt /etc/pki/tls/certs/ca-bundle.crt /etc/ssl/cert.pem /etc/ssl/ca-bundle.pem; do
		[ -s "$f" ] && return 0
	done
	return 1
}
MISSING=""
command -v python3 >/dev/null 2>&1 || MISSING="$MISSING python3"
has_ca || MISSING="$MISSING ca-certificates"
command -v curl >/dev/null 2>&1 || command -v wget >/dev/null 2>&1 || MISSING="$MISSING curl"

if [ -n "$MISSING" ]; then
	PKGS=$MISSING
	[ "$PM" = pacman ] && PKGS=$(echo "$MISSING" | sed 's/python3/python/')
	[ "$PM" = emerge ] && PKGS=$(echo "$MISSING" | sed 's/python3/dev-lang\/python/; s/ca-certificates/app-misc\/ca-certificates/; s/curl/net-misc\/curl/')
	step 2/4 "Paketler kuruluyor:$PKGS"
	case "$PM" in
		apt)    { apt-get update -qq && DEBIAN_FRONTEND=noninteractive apt-get install -y -qq $PKGS; } >/dev/null 2>&1 ;;
		dnf)    dnf install -y -q $PKGS >/dev/null 2>&1 ;;
		yum)    yum install -y -q $PKGS >/dev/null 2>&1 ;;
		apk)    apk add --no-cache $PKGS >/dev/null 2>&1 ;;
		pacman) pacman -S --needed --noconfirm $PKGS >/dev/null 2>&1 ;;
		emerge) emerge --noreplace --quiet $PKGS >/dev/null 2>&1 ;;
		*)      false ;;
	esac || die "Kurulamadı:$PKGS — elle kurup betiği yeniden çalıştırın"
else
	step 2/4 "Paketler zaten kurulu (python3, ca-certificates, curl/wget)"
fi
python3 -c 'import sys; sys.exit(0 if sys.version_info >= (3, 6) else 1)' 2>/dev/null \
	|| die "python3 3.6 veya üstü gerekli (bulunan: $(python3 -V 2>&1))"

# 3) hiztesti komutu: klonlanmış klasörden ya da GitHub'dan
step 3/4 "/usr/local/bin/hiztesti kuruluyor"
SELF_DIR=$(cd "$(dirname "$0")" 2>/dev/null && pwd || true)
TMP=$(mktemp "${TMPDIR:-/tmp}/hiztesti.XXXXXX")
trap 'rm -f "$TMP"' EXIT INT TERM

if [ -n "$SELF_DIR" ] && [ -f "$SELF_DIR/src/hiztesti-linux" ]; then
	cp "$SELF_DIR/src/hiztesti-linux" "$TMP"
	note "kaynak: $SELF_DIR/src/hiztesti-linux"
else
	fetch "$RAW/src/hiztesti-linux" "$TMP" || die "İndirilemedi: $RAW/src/hiztesti-linux"
	note "kaynak: $RAW/src/hiztesti-linux"
fi
sed -i 's/\r$//' "$TMP"
head -n 1 "$TMP" | grep -q 'python3' || die "İndirilen dosya geçerli bir betik değil (depo/dal adını kontrol edin)"
mkdir -p /usr/local/bin
mv "$TMP" /usr/local/bin/hiztesti
chmod 755 /usr/local/bin/hiztesti

# 4) Ookla ikilisi → /usr/local/lib/hiztesti/speedtest
step 4/4 "Ookla Speedtest CLI kuruluyor"
/usr/local/bin/hiztesti --setup || die "Ookla ikilisi kurulamadı"

printf "\n${C_SAGE}✔${C_RST} Kurulum tamamlandı. (Test için root gerekmez.)\n\n"
printf "    hiztesti            canlı ilerlemeli test\n"
printf "    hiztesti --list     yakındaki sunucular\n"
printf "    hiztesti -s <ID>    belirli sunucuyla test\n"
printf "    hiztesti --json     panel / API için JSON\n"
printf "    hiztesti --help     tüm seçenekler\n\n"
