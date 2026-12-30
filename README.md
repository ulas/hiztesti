# hiztesti

**OpenWrt** yönlendiriciler ve **Linux** sistemler için resmi çoklu bağlantılı **Ookla Speedtest CLI**'yi kuran ve sonucu hem terminalde canlı ilerleme çubuğuyla hem de web panelleri (`hx21-panel`, `ubus`, kendi betikleriniz) için tek satır **JSON** olarak veren hafif araç.

![Hız testi sonucu](docs/sonuc.png)

---

## Tek satır kurulum

Kurulum betiği sistemi kendisi tanır: OpenWrt'de `install-openwrt.sh`, diğer Linux sistemlerde `install-linux.sh` çalışır.

**OpenWrt** (router'a SSH ile bağlanıp; varsayılan OpenWrt'de `curl` olmadığı için `wget`):

```sh
wget -qO- https://raw.githubusercontent.com/ulas/hiztesti/main/install.sh | sh
```

**Linux** (Debian, Ubuntu, Raspberry Pi OS, Fedora, RHEL, Alpine, Arch, Gentoo…):

```sh
curl -fsSL https://raw.githubusercontent.com/ulas/hiztesti/main/install.sh | sudo sh
```

Ayrıntılar platform belgelerinde:

| Belge | İçerik |
| :--- | :--- |
| [**OpenWrt**](docs/openwrt.md) | `apk`/`opkg`, çip tanıma, düşük flash (RAM) modu, panel kullanımı, sorun giderme |
| [**Linux**](docs/linux.md) | Dağıtım tanıma (`apt`/`dnf`/`apk`/`pacman`/`emerge`), dosya yerleşimi, root'suz kullanım, cron/systemd örnekleri, sorun giderme |

---

## Platformlar

| | OpenWrt | Linux |
| :--- | :--- | :--- |
| **Komut** | `/usr/bin/hiztesti` (POSIX sh + `ucode`) | `/usr/local/bin/hiztesti` (`python3` ≥ 3.6) |
| **Ookla ikilisi** | `/usr/bin/speedtest` ya da RAM'de `/tmp/hiztesti/speedtest` | `/usr/local/lib/hiztesti/speedtest` |
| **Paket yöneticisi** | `apk` (25.12+), `opkg` (24.10 ve öncesi) | `apt`, `dnf`/`yum`, `apk`, `pacman`, `emerge` |
| **Kurulan bağımlılıklar** | `curl`, `ca-bundle`, `ucode` (yalnız eksikse) | `python3`, `ca-certificates`, `curl` (yalnız eksikse) |
| **Ekran başlığı** | `OpenWrt` | `Linux` |

İki sürüm de **aynı seçenekleri, aynı JSON alanlarını ve aynı çıkış kodlarını** kullanır; bir paneli iki platformda da değiştirmeden çalıştırabilirsiniz.

### İşlemci desteği

Ookla Speedtest CLI yalnız aşağıdaki mimariler için yayınlanıyor. Kurulum betiği çipi **paket kurmadan önce** tanır; desteklenmeyen bir çipte hiçbir şey kurmadan açık bir hata mesajıyla çıkar.

| Ookla ikilisi | OpenWrt paket mimarisi (örnek) | Linux `uname -m` |
| :--- | :--- | :--- |
| `aarch64` | `aarch64_cortex-a53`, `aarch64_cortex-a72`, `aarch64_generic` | `aarch64`, `arm64` |
| `x86_64` | `x86_64` | `x86_64` |
| `i386` | `i386_pentium4`, `i386_pentium-mmx` | `i386` … `i686` |
| `armhf` | `arm_cortex-a7_neon-vfpv4`, `arm_cortex-a9_vfpv3-d16` | `armv7l` + VFPv3/VFPv4 |
| `armel` | `arm_arm926ej-s`, `arm_xscale`, `arm_cortex-a9` (VFP'siz) | `armv5*`, `armv6*`, VFP'siz `armv7l` |
| **Desteklenmiyor** | `mips_*`, `mipsel_*` (ör. MT7621, ath79), `powerpc_*`, `riscv64_*` | `mips*`, `ppc*`, `riscv*`, `loongarch*`, `s390x` |

Gerçek cihazda denenen: Imou HX21 (MediaTek MT7981B, OpenWrt 25.12). Diğer satırlar Ookla'nın yayınladığı ikili listesinden ve tanıma kuralından gelir.

---

## Kullanım

| Komut | Açıklama |
| :--- | :--- |
| `hiztesti` | En yakın sunucuyla canlı ilerlemeli test |
| `hiztesti -s <ID>` | Belirli sunucuyla test (ör. `hiztesti -s 12536`) |
| `hiztesti --list` | Yakındaki sunucular ve ID'leri |
| `hiztesti --list --json` | Sunucu listesi JSON olarak |
| `hiztesti --json` | Panel / API için tek satır JSON |
| `hiztesti --json -s <ID>` | Belirli sunucuyla test, JSON çıktı |
| `hiztesti --setup` | Ookla ikilisini indir / yeniden kur (OpenWrt'de `--ram` ile RAM'e) |
| `hiztesti --version` | hiztesti ve Ookla sürümü, ikilinin yeri |
| `hiztesti --help` | Tüm seçenekler |

### JSON yanıtı

Başarılı:

```json
{
  "ok": true,
  "ping_ms": 87.53,
  "jitter_ms": 5.98,
  "download_mbps": 200.16,
  "upload_mbps": 29.78,
  "packet_loss": 0,
  "server": "Vodafone TR - Esenyurt",
  "server_id": 12536,
  "isp": "Vodafone Turkey",
  "url": "https://www.speedtest.net/result/c/3ce9e964-6f00-45f9-bf9f-116ce813e279",
  "timestamp": "2026-12-05T13:31:20Z"
}
```

Hata (panel yine ayrıştırabilir):

```json
{ "ok": false, "error": "Başka bir hız testi sürüyor (PID 4312)", "code": 3 }
```

### Çıkış kodları

| Kod | Anlamı |
| :---: | :--- |
| `0` | Başarılı |
| `1` | Test başarısız (bağlantı, sunucu vb.) |
| `2` | Hatalı kullanım (ör. `-s` için sayı verilmedi) |
| `3` | Başka bir test sürüyor |
| `4` | Ookla ikilisi yok, indirilemedi ya da çip desteklenmiyor |

Test başarısız olunca (`1`) hata mesajı Türkçe açıklanır, altında Ookla'nın kendi çıkış kodu ve mesajı yazar. JSON'da `error` Türkçe açıklama, `detail` Ookla'nın orijinal mesajı, `exit_code` Ookla'nın çıkış kodudur:

```json
{ "ok": false, "error": "Test limiti aşıldı: aynı dış IP’den (ya da CGNAT havuzundan) kısa sürede çok fazla test ya da sunucu listesi isteği. Bir süre bekleyip tekrar deneyin", "detail": null, "exit_code": 173, "code": 1 }
```

### Ookla çıkış kodları

Ookla'nın kılavuzu yalnız "başarıda 0, hatada sıfırdan farklı" der, değerleri tek tek açıklamaz. Aşağıdakiler gerçek cihazda gözlenen kodlar ve işletim sisteminin `128 + sinyal numarası` kuralıdır.

| Kod | Anlamı |
| :---: | :--- |
| `0` | Başarılı |
| `1` | Genel çalışma hatası: internet bağlantısı, DNS, sunucu yanıtı, geçersiz sunucu ID'si ya da lisans onayı |
| `2` | Hatalı komut satırı parametresi ya da eksik argüman |
| `130` | Test kullanıcı tarafından kesildi (Ctrl+C, SIGINT) |
| `132` | Geçersiz işlemci komutu: ikili bu cihazın işlemcisiyle uyumsuz (SIGILL) |
| `134` | Program kendini zorla sonlandırdı: yetersiz RAM ya da çalışma zamanı hatası (SIGABRT) |
| `137` | İşletim sistemi süreci zorla sonlandırdı, çoğunlukla bellek yetmedi (SIGKILL) |
| `139` | Bellek erişim hatası: bozuk inmiş dosya ya da uyumsuz kütüphane (SIGSEGV) |
| `143` | Süreç sonlandırıldı: kill komutu ya da yeniden başlatma (SIGTERM) |
| `173` | Test limiti aşıldı: aynı dış IP'den (ya da CGNAT havuzundan) kısa sürede çok fazla test ya da sunucu listesi isteği |

Ookla bir hata mesajı da verirse (ör. `Network is unreachable`, `Failed to resolve host`, `NoServers`) açıklama mesajdan çıkarılır; bu, koddan daha ayrıntılıdır.

---

## Kaldırma

Kaldırma betiği de sistemi kendisi tanır:

**OpenWrt:**

```sh
wget -qO- https://raw.githubusercontent.com/ulas/hiztesti/main/uninstall.sh | sh
```

**Linux:**

```sh
curl -fsSL https://raw.githubusercontent.com/ulas/hiztesti/main/uninstall.sh | sudo sh
```

Yalnız bu aracın dosyaları silinir; kurulumda eklenen sistem paketleri (`curl`, `ucode`, `python3` …) başka araçlar da kullanabileceği için yerinde bırakılır. Silinen dosyaların listesi platform belgelerinde.

---

## Depo yapısı

| Dosya | Görev |
| :--- | :--- |
| `install.sh` / `uninstall.sh` | Sistemi tanıyıp doğru platform betiğini çalıştırır |
| `install-openwrt.sh` / `uninstall-openwrt.sh` | OpenWrt kurulumu / kaldırma |
| `install-linux.sh` / `uninstall-linux.sh` | Linux kurulumu / kaldırma |
| `src/hiztesti` | OpenWrt komutu (sh + ucode) |
| `src/hiztesti-linux` | Linux komutu (python3) |
| `docs/` | Platform belgeleri ve ekran görüntüleri |

Ekran görüntüleri şimdilik test ortamında, Ookla'nın gerçek JSONL çıktı biçimiyle üretilmiş **örnek çıktılardır**; gerçek cihaz görüntüleri eklendikçe yerlerini alacaktır.
