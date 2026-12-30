# hiztesti — Linux

[← Ana sayfa](../README.md) · [OpenWrt belgesi](openwrt.md)

Linux sürümü tek dosyalık bir `python3` betiğidir (Python 3.6+, ek modül gerekmez). OpenWrt sürümüyle aynı seçenekleri, aynı JSON alanlarını ve aynı çıkış kodlarını kullanır.

![Sonuç ekranı](linux-sonuc.png)

---

## Desteklenen sistemler

Kurulum betiği dağıtımı `/etc/os-release` içindeki `ID` / `ID_LIKE` değerlerinden tanır; tanıyamazsa sistemde bulduğu paket yöneticisini kullanır.

| Dağıtım ailesi | Tanınan kimlikler | Paket yöneticisi | Kurulan paketler (yalnız eksikse) |
| :--- | :--- | :--- | :--- |
| Debian | `debian`, `ubuntu`, `raspbian`, `linuxmint`, `pop`, `kali`, `zorin` … | `apt-get` | `python3`, `ca-certificates`, `curl` |
| Red Hat | `fedora`, `rhel`, `centos`, `rocky`, `almalinux`, `ol`, `amzn` | `dnf` (yoksa `yum`) | `python3`, `ca-certificates`, `curl` |
| Alpine | `alpine`, `postmarketos` | `apk` | `python3`, `ca-certificates`, `curl` |
| Arch | `arch`, `manjaro`, `endeavouros`, `garuda`, `artix`, `cachyos` | `pacman` | `python`, `ca-certificates`, `curl` |
| Gentoo | `gentoo`, `funtoo`, `calculate` | `emerge` | `dev-lang/python`, `app-misc/ca-certificates`, `net-misc/curl` |

Alpine de `apk` kullanır; OpenWrt 25.12 ile karışmaması için OpenWrt, `/etc/openwrt_release` dosyasından ayrıca tanınır.

**İşlemci:** `uname -m` ve `/proc/cpuinfo` okunur. `aarch64`, `x86_64`, `i386`–`i686`, `armv7l` (VFPv3/VFPv4 varsa `armhf`, yoksa `armel`), `armv5`/`armv6` (`armel`). Raspberry Pi'lerde 64-bit çekirdekte `aarch64`, 32-bit Raspberry Pi OS'ta `armhf` ikilisi kurulur. `riscv64`, `ppc64le`, `s390x`, `mips*` ve `loongarch64` için Ookla ikili yayınlamadığından kurulum **hiçbir paket kurmadan** çıkar.

---

## Kurulum

### Tek satır (önerilen)

```sh
curl -fsSL https://raw.githubusercontent.com/ulas/hiztesti/main/install.sh | sudo sh
```

`curl` yoksa:

```sh
wget -qO- https://raw.githubusercontent.com/ulas/hiztesti/main/install.sh | sudo sh
```

`install.sh` sistemin OpenWrt olmadığını görür ve `install-linux.sh`'yi çalıştırır. Doğrudan da çağırabilirsiniz:

```sh
curl -fsSL https://raw.githubusercontent.com/ulas/hiztesti/main/install-linux.sh | sudo sh
```

![Linux kurulumu](linux-kurulum.png)

Betik sırasıyla:

0. **Sistemi ve çipi tanır:** dağıtım adı, `uname -m` ve indirilecek Ookla ikilisi. Çip desteklenmiyorsa burada durur.
1. Paket yöneticisini seçer (`apt` / `dnf` / `yum` / `apk` / `pacman` / `emerge`).
2. `python3`, `ca-certificates` ve `curl`'den **eksik olanları** kurar; `wget` varsa `curl` istenmez. Ardından Python sürümünün 3.6 veya üstü olduğunu denetler.
3. `/usr/local/bin/hiztesti` komutunu yerleştirir.
4. `hiztesti --setup` ile Ookla ikilisini `/usr/local/lib/hiztesti/speedtest` yoluna indirir.

### Git ile

```sh
git clone https://github.com/ulas/hiztesti.git
```

```sh
cd hiztesti
```

```sh
sudo sh install.sh
```

### Dosya yerleşimi

| Yol | İçerik |
| :--- | :--- |
| `/usr/local/bin/hiztesti` | Komut |
| `/usr/local/lib/hiztesti/speedtest` | Ookla Speedtest CLI ikilisi |
| `/etc/hiztesti.conf` | Yapılandırma (Ookla sürümü, ikilinin yolu) |
| `/tmp/hiztesti.lock` | Test sürerken kilit |

Ookla'nın kendi deposundan kurulan `speedtest` paketiyle ya da `speedtest-cli` (Python) ile çakışmaz; hiztesti kendi ikilisini ayrı klasörde tutar.

---

## Kullanım

Kurulum root ister; **test için root gerekmez**, her kullanıcı çalıştırabilir.

Komutlar, JSON alanları ve çıkış kodları iki platformda aynıdır; bkz. [ana sayfa](../README.md#kullanım). Linux'ta `--setup` root ister (`sudo hiztesti --setup`); RAM modu (`--ram`) yalnız OpenWrt'de vardır.

| Test sürerken | Sonuç |
| :---: | :---: |
| ![Canlı ilerleme](linux-canli.png) | ![Sonuç](linux-sonuc.png) |

### Zamanlanmış test (cron)

Her saat başı sonucu bir dosyaya eklemek için (`crontab -e`):

```cron
0 * * * * /usr/local/bin/hiztesti --json >> /var/log/hiztesti.jsonl 2>&1
```

Aynı anda ikinci test başlamaz; çakışmada satıra `{"ok":false,…,"code":3}` yazılır.

### systemd zamanlayıcısı

`/etc/systemd/system/hiztesti.service`:

```ini
[Unit]
Description=hiztesti hız testi
Wants=network-online.target
After=network-online.target

[Service]
Type=oneshot
ExecStart=/bin/sh -c '/usr/local/bin/hiztesti --json >> /var/log/hiztesti.jsonl'
```

`/etc/systemd/system/hiztesti.timer`:

```ini
[Unit]
Description=hiztesti saatlik

[Timer]
OnCalendar=hourly
RandomizedDelaySec=5min
Persistent=true

[Install]
WantedBy=timers.target
```

Dosyaları kaydettikten sonra systemd'yi yenileyin:

```sh
sudo systemctl daemon-reload
```

Zamanlayıcıyı açın ve başlatın:

```sh
sudo systemctl enable --now hiztesti.timer
```

---

## Kaldırma

```sh
curl -fsSL https://raw.githubusercontent.com/ulas/hiztesti/main/uninstall.sh | sudo sh
```

ya da klonlanmış klasörden `sudo sh uninstall.sh`.

Silinenler: `/usr/local/bin/hiztesti`, `/usr/local/lib/hiztesti/`, `/etc/hiztesti.conf`, test kilidi ve Ookla lisans önbelleği (`/root/.config/ookla` ile `sudo`'yu çağıran kullanıcının `~/.config/ookla` klasörü). Süren bir test varsa durdurulur.

`python3`, `ca-certificates` ve `curl` başka araçlar tarafından da kullanıldığı için **kaldırılmaz**. Cron satırını ya da systemd zamanlayıcısını eklediyseniz onları elle kaldırın.

---

## Sorun giderme

* **`Bu çip (riscv64) için Ookla Speedtest CLI yayınlanmıyor`:** Ookla bu mimari için ikili yayınlamıyor; kurulum hiçbir şey kurmadan çıkmıştır.
* **`Root yetkisi gerekli`:** Kurulum ve kaldırma `sudo` ile çalıştırılmalı: `… | sudo sh`.
* **`Kurulamadı: python3 …`:** Paket deposuna ulaşılamadı. Paketleri elle kurup (`sudo apt install python3 ca-certificates curl` vb.) betiği yeniden çalıştırın.
* **`python3 3.6 veya üstü gerekli`:** Çok eski bir dağıtım (ör. CentOS 7). Daha yeni bir Python kurun.
* **`İndirilemedi: https://install.speedtest.net/…`:** İnternet bağlantısını, vekil sunucu (proxy) ayarını ve `ca-certificates` paketini kontrol edin. Sistem saati yanlışsa sertifika doğrulaması başarısız olur.
* **`HATA: Başka bir hız testi sürüyor`:** Önceki test hâlâ çalışıyor. Bitmesini bekleyin; takılı kaldıysa `rm -rf /tmp/hiztesti.lock`.
* **Renkler bozuk görünüyor:** Terminalin 24-bit rengi desteklemesi gerekir (GNOME Terminal, Konsole, Windows Terminal, iTerm2, kitty desteklemektedir). Betik ve otomasyon için `--json` kullanın.
