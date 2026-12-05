#!/bin/sh
# hiztesti — OpenWrt'den kaldırma (ROUTER üzerinde, root olarak çalıştırın)
#
#   wget -qO- https://raw.githubusercontent.com/ulas/hiztesti/main/uninstall.sh | sh
#
# Yalnız bu aracın dosyalarını siler. curl, ca-bundle ve ucode sistem
# paketlerine dokunmaz (başka araçlar da kullanıyor olabilir).

C_SAGE='\033[1;38;2;8;217;214m'; C_GR='\033[38;2;158;158;158m'; C_RST='\033[0m'

printf "\n${C_SAGE}▍${C_RST} hiztesti — OpenWrt'ten kaldırılıyor\n\n"

if [ "$(id -u)" -ne 0 ]; then
	echo "HATA: Root olarak çalıştırın." >&2
	exit 1
fi

# Kurulum yolu yapılandırmadan okunur (flash: /usr/bin, RAM: /tmp/hiztesti)
SPEEDTEST_BIN="/usr/bin/speedtest"
[ -f /etc/hiztesti.conf ] && . /etc/hiztesti.conf

# Süren testi durdur
if [ -d /tmp/hiztesti.lock ]; then
	PID=$(cat /tmp/hiztesti.lock/pid 2>/dev/null || true)
	[ -n "$PID" ] && kill "$PID" 2>/dev/null && printf "${C_GR}    süren test durduruldu (PID %s)${C_RST}\n" "$PID"
	rm -rf /tmp/hiztesti.lock
fi
killall speedtest 2>/dev/null || true

for f in /usr/bin/hiztesti "$SPEEDTEST_BIN" /usr/bin/speedtest /etc/hiztesti.conf; do
	[ -e "$f" ] && rm -f "$f" && printf "${C_GR}    - %s${C_RST}\n" "$f"
done
rm -rf /tmp/hiztesti /tmp/hiztesti-setup.* /tmp/hiztesti.out.* /tmp/hiztesti-web.json*

# LuCI sayfası (Tanılama eski tek sayfalık haline döner)
LUCI_REMOVED=0
for f in /usr/share/luci/menu.d/luci-zz-hiztesti.json /usr/share/rpcd/acl.d/luci-app-hiztesti.json \
         /www/luci-static/resources/view/network/hiztesti.js /usr/lib/lua/luci/i18n/hiztesti.tr.lmo; do
	[ -e "$f" ] && rm -f "$f" && printf "${C_GR}    - %s${C_RST}\n" "$f" && LUCI_REMOVED=1
done
if [ "$LUCI_REMOVED" = 1 ]; then
	rm -f /tmp/luci-indexcache* 2>/dev/null
	rm -rf /tmp/luci-modulecache 2>/dev/null
	[ -x /etc/init.d/rpcd ] && /etc/init.d/rpcd reload >/dev/null 2>&1
	[ -x /etc/init.d/uhttpd ] && /etc/init.d/uhttpd restart >/dev/null 2>&1
fi

# Ookla lisans / GDPR onay önbelleği
[ -d /root/.config/ookla ] && rm -rf /root/.config/ookla && printf "${C_GR}    - /root/.config/ookla${C_RST}\n"

printf "\n${C_SAGE}✔${C_RST} Kaldırıldı. (curl, ca-bundle ve ucode paketleri yerinde bırakıldı.)\n"
[ "$LUCI_REMOVED" = 1 ] && printf "    LuCI'den çıkış yapıp yeniden girin; Tanılama eski haline döner.\n"
printf "\n"
