#!/usr/bin/env bash

BETIK_DIZINI="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

AYAR_DOSYASI="$BETIK_DIZINI/config/ayarlar.conf"

if [[ ! -f "$AYAR_DOSYASI" ]]; then
	echo "Hata: Yapilandirma dosyasi bulunamadi ($AYAR_DOSYASI)" >&2
	exit 1
fi

# shellcheck source=config/ayarlar.conf
source "$AYAR_DOSYASI"


CEKIRDEK_DOSYASI="$BETIK_DIZINI/lib/cekirdek.sh"

if [[ ! -f "$CEKIRDEK_DOSYASI" ]]; then
	echo "Hata: Cekirdek kutuphane dosyasi bulunamadi ($CEKIRDEK_DOSYASI)" >&2
	exit 1
fi

# shellcheck source=lib/cekirdek.sh
source "$CEKIRDEK_DOSYASI"

AG_ISLEMLERI_DOSYASI="$BETIK_DIZINI/lib/ag_islemleri.sh"

if [[ ! -f "$AG_ISLEMLERI_DOSYASI" ]]; then
	echo "Hata: Ag islemleri dosyasi bulunamadi ($AG_ISLEMLERI_DOSYASI)" >&2
	exit 1
fi

# shellcheck source=lib/ag_islemleri.sh
source "$AG_ISLEMLERI_DOSYASI"

RAPOR_MODULU_DOSYASI="$BETIK_DIZINI/lib/rapor.sh"

if [[ ! -f "$RAPOR_MODULU_DOSYASI" ]]; then
	echo "Hata: Rapor kutuphane dosyasi bulunamadi ($RAPOR_MODULU_DOSYASI)" >&2
	exit 1
fi

# shellcheck source=lib/rapor.sh
source "$RAPOR_MODULU_DOSYASI"

CRON_MODULU_DOSYASI="$BETIK_DIZINI/lib/cron.sh"

if [[ ! -f "$CRON_MODULU_DOSYASI" ]]; then
	echo "Hata: Cron kutuphane dosyasi bulunamadi ($CRON_MODULU_DOSYASI)" >&2
	exit 1
fi

# shellcheck source=lib/cron.sh
source "$CRON_MODULU_DOSYASI"

TUI_MODULU_DOSYASI="$BETIK_DIZINI/lib/tui.sh"

if [[ ! -f "$TUI_MODULU_DOSYASI" ]]; then
	echo "Hata: TUI kutuphane dosyasi bulunamadi ($TUI_MODULU_DOSYASI)" >&2
	exit 1
fi

# shellcheck source=lib/tui.sh
source "$TUI_MODULU_DOSYASI"

GUI_MODULU_DOSYASI="$BETIK_DIZINI/lib/gui.sh"

if [[ ! -f "$GUI_MODULU_DOSYASI" ]]; then
	echo "Hata: GUI kutuphane dosyasi bulunamadi ($GUI_MODULU_DOSYASI)" >&2
	exit 1
fi

# shellcheck source=lib/gui.sh
source "$GUI_MODULU_DOSYASI"


yardim_mesaji(){
		echo "Ag Tanilama Araci Kullanımı"
		echo " ./ag_tanilama_araci.sh --cli                : Komut Satirinda Calistirilir"
		echo " ./ag_tanilama_araci.sh --hedef <adres>      : Belirtilen tek bir hedef icin ping, DNS ve port testi yapar"
		echo " ./ag_tanilama_araci.sh --rapor              : Kontrolleri yapar ve ozet raporu dosyaya kaydeder"
		echo " ./ag_tanilama_araci.sh --cron-ekle [zaman]  : Otomatik rapor gorevini crontab'a ekler (varsayilan: \"0 * * * *\")"
		echo " ./ag_tanilama_araci.sh --cron-durum         : Zamanlanmis rapor gorevinin durumunu gosterir"
		echo " ./ag_tanilama_araci.sh --cron-kaldir        : Otomatik rapor gorevini crontab'dan kaldirir"
		echo " ./ag_tanilama_araci.sh --tui                : Terminal Arayuzu (whiptail) ile acar"
		echo " ./ag_tanilama_araci.sh --gui                : Grafik Arayuz (Zenity/YAD) ile acar"
		echo " ./ag_tanilama_araci.sh --yardim             : Hangi komutun ne ise yaradigini anlatan bu mesaji gosterir"
}

case "$1" in
	    --cli)
		log_bilgi "Uygulama CLI kipinde baslatildi."
		if ! bagimlilik_kontrolu; then
			exit 1
		fi

		echo "CLI secildi. (Hedef sayisi: ${#hedefler[@]}, Zaman asimi: ${zaman_asimi} saniye)"
		
		if ! yerel_ag_bilgisi; then
			log_hata "Yerel ag bilgisi bulunamadi"
			exit 1
		fi

		if ! sunucu_kontrolleri; then
			log_hata "Sunucu kontrolleri tamamlanamadi"
			exit 1
		fi

		if ! dinlenen_portlar; then
			log_hata "Dinlenen portlar listelenemedi"
			exit 1
		fi
		
		log_bilgi "CLI islemleri tamamlandi."
		;;
	    --hedef)
		log_bilgi "Tekil hedef kontrolu baslatildi: ${2:-}"
		if ! bagimlilik_kontrolu; then
			exit 1
		fi

		if [[ -z "${2:-}" ]]; then
			echo "Hata: --hedef parametresi icin bir IP veya alan adi belirtmelisiniz." >&2
			echo "Ornek: ./ag_tanilama_araci.sh --hedef pardus.org.tr" >&2
			exit 1
		fi

		if ! tek_hedef_kontrol "$2"; then
			exit 1
		fi

		log_bilgi "Tekil hedef kontrolu tamamlandi: $2"
		;;
	    --rapor)
		log_bilgi "Uygulama RAPOR kipinde baslatildi."
		if ! bagimlilik_kontrolu; then
			exit 1
		fi

		if ! rapor_dosyasi="$(rapor_olustur)"; then
			log_hata "Rapor olusturulamadi."
			exit 1
		fi

		echo "Rapor olusturuldu: $rapor_dosyasi"
		echo ""
		head -n 16 "$rapor_dosyasi"
		log_bilgi "RAPOR kipi tamamlandi."
		;;
	    --cron-ekle)
		if ! cron_ekle "$2"; then
			exit 1
		fi
		;;
	    --cron-durum)
		cron_durum
		;;
	    --cron-kaldir)
		if ! cron_kaldir; then
			exit 1
		fi
		;;
	    --tui)
		if ! tui_baslat; then
			exit 1
		fi
		;;
	    --gui)
		if ! gui_baslat; then
			exit 1
		fi
		;;
	        --yardim|-h)
	    	yardim_mesaji
	    	exit 0
	    	;;
	        "")
		echo "Hata! Bir calisma kipi secmelisiniz." >&2
		yardim_mesaji
		exit 1
		;;
	        *)	
		echo "Hata! Gecersiz parametre girildi '$1'" >&2
		yardim_mesaji
		exit 1
		;;
	esac
