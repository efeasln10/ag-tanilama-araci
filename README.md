## 1. Proje Tanıtımı
Proje, Pardus Üzerinde çalışacak şekilde Bash ile geliştirilen, CLI, TUI (whiptail) ve GUI (Zenity) çalışma kiplerini tek modüler yapı üzerinde birleştiren bir Ağ Tanılama Aracı oluşturmayı hedeflemektedir.

## 2. Özellikler
* Yerel ağ bilgilerini görüntüleme (IPv4, varsayılan ağ geçidi, DNS)
* Sunucu erişilebilirlik, isim çözümleme ve port kontrolleri
* Tekil/özel hedef testi ve arayüzden hedef listesi yönetimi
* Bilgisayarda dinlenen TCP/UDP portları ve kullanan programları listeleme
* Özet raporu üretme ve  crontab ile otomatik zamanlama
* Tarih-saat damgalı işlem ve hata loglama

## 3. Klasör Yapısı
```text
ag-tanilama-araci/
    ├── ag_tanilama_araci.sh   # Ana giriş betiği ve kip seçici
    ├── config/
    │   └── ayarlar.conf       # Hedefler, portlar, zaman aşımı ve log/rapor yolları
    ├── lib/
    │   ├── cekirdek.sh        # Loglama, bağımlılık kontrolü ve hedef listesi yönetimi
    │   ├── ag_islemleri.sh    # Yerel ağ, ping/DNS/port ve dinlenen port kontrolleri
    │   ├── rapor.sh           # Başarılı/başarısız özet rapor üretici
    │   ├── cron.sh            # Crontab ekleme, durum ve kaldırma
    │   ├── tui.sh             # whiptail terminal arayüzü
    │   └── gui.sh             # Zenity grafik arayüzü
    ├── logs/                  # Çalışma zamanı işlem ve hata günlükleri
    └── reports/               # Tarih damgalı özet raporlar
```


## 4. Bağımlılıklar ve Kurulum
### 4.1 Gerekli Paketler
* iproute2 -> ip ve ss komutları için (yerel IP, ağ geçidi, dinlenen portlar)
* iputils-ping -> ping erişilebilirlik ve gecikme ölçümü için
* dnsutils -> dig DNS çözümleme için
* netcat-openbsd -> nc port kontrolü için
* cron -> otomatik zamanlama için
* whiptail -> TUI (terminal arayüzü) için
* zenity -> GUI (arayüzü) için

Tek komutla kurulum:
```bash
sudo apt update
sudo apt install -y iproute2 iputils-ping dnsutils netcat-openbsd cron whiptail zenity
```
### 4.2 Projeyi İndirme ve Çalıştırma İzni
```bash
git clone https://github.com/efeasln10/ag-tanilama-araci.git
cd ag-tanilama-araci
chmod +x ag_tanilama_araci.sh
```

## 5. Kullanım Kılavuzu
### 5.1 Komut Satırı (CLI), Rapor ve Cron
```bash
./ag_tanilama_araci.sh --cli                  # Tüm ağ tanılamasını terminalde çalıştırır 
./ag_tanilama_araci.sh --hedef pardus.org.tr  # Tek bir hedef için ping, DNS ve port testi
./ag_tanilama_araci.sh --rapor                # Özet raporu reports/ klasörüne kaydeder
./ag_tanilama_araci.sh --cron-ekle            # Her saat başı otomatik rapor ekler
./ag_tanilama_araci.sh --cron-durum           # Aktif cron görevini gösterir
./ag_tanilama_araci.sh --cron-kaldir          # Cron görevini kaldırır
./ag_tanilama_araci.sh --yardim               # Yardım mesajını gösterir
```
### 5.2 Terminal Arayüzü (TUI - whiptail) ve Grafik Arayüz (GUI - Zenity)
```bash
./ag_tanilama_araci.sh --tui   # whiptail tabanlı etkileşimli terminal menüsü 
./ag_tanilama_araci.sh --gui   # Zenity tabanlı grafik masaüstü arayüzü 
```

## 6. Ekran Görüntüleri
### CLI Kipi
![CLI Çıktısı](ag-tanilama-araci-cli.png)

### TUI Kipi
![TUI Arayüzü](ag-tanilama-araci-tui.png)

### GUI Kipi
![GUI Arayüzü](ag-tanilama-araci-gui.png)

## 7. Zorunlu Özellikler Tablosu

| No | Özellik | Dosya ve Satır Numaraları |
|----|---------|---------------------------|
| 1 | Üç çalışma kipi (CLI, TUI, GUI) | `ag_tanilama_araci.sh` (90–172), `lib/tui.sh` (127–207), `lib/gui.sh` (175–300) |
| 2 | Cron ile zamanlama | `lib/cron.sh` (14–92), `ag_tanilama_araci.sh` (150–162) |
| 3 | Günlük (log) tutma (`>>` ve `2>>`) | `lib/cekirdek.sh` (3–27) |
| 4 | Fonksiyonlar (en az 3) | `lib/cekirdek.sh` (3–154), `lib/ag_islemleri.sh` (3–243), `lib/rapor.sh` (3–83), `lib/cron.sh` (5–92) |
| 5 | Koşul ve döngüler (`if`, `case`, `for`/`while`) | `ag_tanilama_araci.sh` (`case`: 90–187), `lib/ag_islemleri.sh` (`for`: 164, 191), `lib/tui.sh` (`while`: 149), `lib/gui.sh` (`while`: 205) |
| 6 | Dizi (Bash dizisi) | `config/ayarlar.conf` (`hedefler`: 2, `portlar`: 4), `lib/cekirdek.sh` (`gerekli_araclar`: 30) |
| 7 | Pipe zinciri (en az 3 komut) | `lib/ag_islemleri.sh` (`ip \| grep \| awk`: 11, `grep \| awk \| paste`: 23, `dig \| grep \| head`: 86, `ss \| awk \| sort`: 211–228) |
| 8 | Düzenli ifade (`grep` / `awk`) | `lib/ag_islemleri.sh` (11, 23, 56, 86, 211–228), `lib/rapor.sh` (44–45) |
| 9 | Ayarlar (ayar dosyası) | `config/ayarlar.conf` (1–11), `ag_tanilama_araci.sh` (5–13) |
| 10 | Hata kontrolü (çıkış kodu, bağımlılık, yetki, hatalı girdi) | `lib/cekirdek.sh` (`bagimlilik_kontrolu`: 29–50), `lib/ag_islemleri.sh` (`EUID`  yetki uyarısı: 206–209), `lib/cron.sh` (46–50), `lib/gui.sh` (190–194), `ag_tanilama_araci.sh` (122–126, 177–186) |



