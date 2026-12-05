# hiztesti — OpenWrt

[← Ana sayfa](../README.md) · [Linux belgesi](linux.md)

OpenWrt sürümü POSIX `sh` ve OpenWrt'nin yerleşik `ucode`'u ile yazılmıştır; `jq` ya da `python` gerekmez.

![Sonuç ekranı](sonuc.png)

---

## Özellikler

* **curl gerektirmeden kurulum:** Varsayılan OpenWrt'de `curl` yoktur. Kurulum, OpenWrt ile gelen HTTPS destekli `uclient-fetch` (`wget`) ile başlar; ardından `curl`, `ca-bundle` ve `ucode`'dan eksik olanları kurar.
* **Paket yöneticisi tanıma:** OpenWrt 25.12+ (`apk`) ve 24.10 ve öncesi (`opkg`).
* **Çip tanıma:** Mimari `/etc/openwrt_release` içindeki paket mimarisinden (`DISTRIB_ARCH`) okunur, gerekirse `uname -m` ve `/proc/cpuinfo` ile tamamlanır. 32-bit ARM'de VFPv3/VFPv4 olan çekirdeklere `armhf`, diğerlerine `armel` ikilisi kurulur. MIPS gibi Ookla'nın desteklemediği çiplerde **hiçbir paket kurulmadan** çıkılır.
* **Düşük flash desteği:** Kurulum boş flash alanını gösterir. Yer yoksa (ya da `HIZTESTI_RAM=1` ile) ikili RAM'e (`/tmp`) kurulur; yeniden başlatmadan sonra ilk testte kendiliğinden tekrar indirilir.
* **Canlı terminal çıktısı:** OpenWrt yazı başlığı, renk geçişli ilerleme çubukları (indirme turkuaz #08D9D6, yükleme pembe #FF2E63, ping gri #EAEAEA); biten aşamalar ekranda kalır. Koyu terminal zemininde yazılar en az 4.5:1 kontrast. Test sırasında imleç gizlenir, Ctrl+C ile kesilse bile geri gelir.
* **Panel için JSON** ve **tek test kilidi** (panelden çift tıklamada ikinci test başlamaz).

---

## Ekran görüntüleri

> Görüntüler bir test ortamında, Ookla'nın gerçek JSONL çıktı biçimiyle üretilmiş **örnek çıktılardır**. Değerler bir Vodafone hattında alınmış gerçek bir sonuçla aynıdır.

| Kurulum (curl olmadan) | Test sürerken |
| :---: | :---: |
| ![Kurulum](kurulum.png) | ![Canlı ilerleme](canli.png) |

| Sunucu listesi | Panel / API JSON çıktısı |
| :---: | :---: |
| ![Sunucu listesi](liste.png) | ![JSON çıktısı](json.png) |

<details>
<summary>Hata durumu (ör. internet yok)</summary>

![Hata durumu](hata.png)

</details>

---

## Desteklenen sistemler

| Bileşen | Değerler |
| :--- | :--- |
| **OpenWrt** | 21.02, 22.03, 23.05, 24.10 (`opkg`) · 25.12+ / snapshot (`apk`) |
| **Çip** | `aarch64_*`, `x86_64`, `i386_*`, `arm_*` (VFP'li → `armhf`, VFP'siz → `armel`) |
| **Desteklenmeyen** | `mips_*`, `mipsel_*` (ör. MT7621, ath79/QCA95xx), `powerpc_*`, `riscv64_*` — Ookla bu çipler için ikili yayınlamıyor |
| **Gerçek cihazda denenen** | Imou HX21 (MediaTek MT7981B Filogic, OpenWrt 25.12) |

Cihazınızın paket mimarisini görmek için:

```sh
grep DISTRIB_ARCH /etc/openwrt_release
```

`ucode` OpenWrt 23.05'ten beri varsayılan olarak gelir; daha eski sürümlerde kurulum betiği onu da kurar.

---

## Kurulum

### Tek satır (önerilen)

```sh
wget -qO- https://raw.githubusercontent.com/ulas/hiztesti/main/install.sh | sh
```

`install.sh` sistemin OpenWrt olduğunu görür ve `install-openwrt.sh`'yi çalıştırır. Doğrudan da çağırabilirsiniz:

```sh
wget -qO- https://raw.githubusercontent.com/ulas/hiztesti/main/install-openwrt.sh | sh
```

Betik sırasıyla:

0. **Sistemi ve çipi tanır:** OpenWrt sürümü, hedef (`mediatek/filogic` gibi), cihaz modeli, paket mimarisi, indirilecek Ookla ikilisi ve boş flash alanı. Çip desteklenmiyorsa burada durur.
1. Paket yöneticisini bulur (`apk` / `opkg`).
2. `curl`, `ca-bundle` ve `ucode`'dan **eksik olanları** kurar (hepsi varsa paket listesini güncellemez bile).
3. `/usr/bin/hiztesti` komutunu yerleştirir.
4. `hiztesti --setup` ile Ookla ikilisini indirir: flash'ta yer varsa `/usr/bin/speedtest`, yoksa `/tmp/hiztesti/speedtest`.

Eski sürümün (2.1.0) LuCI "Hız Testi" sayfası kuruluysa kurulum onun dosyalarını da kaldırır; Ağ → Tanılama eski tek sayfalık haline döner.

### Düşük flash'lı cihazlar

İkiliyi baştan RAM'e kurmak için:

```sh
wget -qO- https://raw.githubusercontent.com/ulas/hiztesti/main/install.sh | HIZTESTI_RAM=1 sh
```

RAM modunda ikili yeniden başlatmada silinir; ilk `hiztesti` çağrısı onu kendiliğinden tekrar indirir. Seçim `/etc/hiztesti.conf` dosyasında tutulur ve istenince değiştirilebilir:

Yer varsa flash'a (yoksa yine RAM'e):

```sh
hiztesti --setup
```

RAM'e:

```sh
hiztesti --setup --ram
```

### Git ile

```sh
git clone https://github.com/ulas/hiztesti.git
```

```sh
cd hiztesti
```

```sh
sh install.sh
```

---

## Kullanım

Komutlar, JSON alanları ve çıkış kodları iki platformda aynıdır; bkz. [ana sayfa](../README.md#kullanım). OpenWrt'ye özgü seçenek:

| Komut | Açıklama |
| :--- | :--- |
| `hiztesti --setup --ram` | Ookla ikilisini flash yerine RAM'e (`/tmp`) kur |

Panelden çağırmak için örnek (`rpcd` / CGI içinden) — tek satır JSON, hata da JSON:

```sh
hiztesti --json
```

Sunucu seçici için liste:

```sh
hiztesti --list --json
```

---

## Kaldırma

```sh
wget -qO- https://raw.githubusercontent.com/ulas/hiztesti/main/uninstall.sh | sh
```

ya da klonlanmış klasörden `sh uninstall.sh`.

Silinenler: `/usr/bin/hiztesti`, Ookla ikilisi (flash veya RAM), `/etc/hiztesti.conf`, `/tmp/hiztesti*` ve Ookla lisans önbelleği (`/root/.config/ookla`). Süren bir test varsa durdurulur. Eski sürümün (2.1.0) LuCI Hız Testi sayfası kuruluysa onun dosyaları da silinir.

`curl`, `ca-bundle` ve `ucode` başka araçlar tarafından da kullanılabileceği için **kaldırılmaz**.

---

## Gerçek ekran görüntüsü ekleme

Bu klasördeki OpenWrt görüntüleri şimdilik örnek çıktıdır. Gerçeklerini eklemek için router'da aşağıdakileri çalıştırıp terminal penceresinin görüntüsünü alın ve **aynı dosya adlarıyla** `docs/` altına koyun:

| Dosya | Komut / an |
| :--- | :--- |
| `docs/kurulum.png` | Temiz bir cihazda `wget -qO- …/install.sh \| sh` |
| `docs/canli.png` | `hiztesti` — indirme sürerken |
| `docs/sonuc.png` | `hiztesti` — test bittiğinde |
| `docs/liste.png` | `hiztesti --list` |
| `docs/json.png` | `hiztesti --json` |
| `docs/hata.png` | (isteğe bağlı) WAN kablosu çıkarılmışken `hiztesti` |

İpuçları: Windows Terminal'de pencereyi ~100 sütuna getirip yazı tipi boyutunu 14–16 pt yapın; görüntüyü 2x ölçekte (Win+Shift+S) alın. `hiztesti` dış IP'yi ekrana yazmaz.

---

## Sorun giderme

* **`Bu çip (mipsel_24kc) için Ookla Speedtest CLI yayınlanmıyor`:** Cihazın işlemcisi MIPS. Ookla bu mimari için ikili yayınlamadığından hiztesti bu cihazda çalışamaz; kurulum hiçbir şey kurmadan çıkmıştır.
* **`wget: SSL support not available` / `uclient-fetch: ... error`:** HTTPS desteği eksik. `apk add libustream-mbedtls ca-bundle` (25.12+) veya `opkg update && opkg install libustream-mbedtls ca-bundle` (24.10 ve öncesi).
* **`Connection failed` ya da sertifika hatası:** Router saati yanlış olabilir; `date` ile kontrol edin, NTP'nin çalıştığından emin olun.
* **`-ash: syntax error: unexpected "("`:** Komutu kopyalarken Markdown bağlantı biçimi (`[https://...](https://...)`) kalmış. Bu sayfadaki kod bloklarındaki düz komutu kullanın.
* **`HATA: Başka bir hız testi sürüyor`:** Önceki test hâlâ çalışıyor. Bitmesini bekleyin; takılı kaldıysa `rm -rf /tmp/hiztesti.lock`.
* **`Ookla ikilisi bulunamadı`:** `hiztesti --setup` çalıştırın. RAM modunda internet bağlantısı yoksa ikili yeniden indirilemez.
* **Beklenenden düşük hız (ör. 100 Mbps altı):** **Ağ → Güvenlik Duvarı → Yönlendirme/NAT boşaltma** altında **yazılım** ve **donanım akış boşaltmayı** etkinleştirin. Ookla testi router işlemcisinde çalıştığı için çok yüksek hızlarda (≥500 Mbps) CPU sınırına takılabilir; kablolu bir bilgisayardan yapılan testle karşılaştırın.
