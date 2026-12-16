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

yardim_mesaji(){
		echo "Ag Tanilama Araci Kullanımı"
		echo " ./ag_tanilama_araci.sh --cli    : Komut Satirinda Calistirilir"
		echo " ./ag_tanilama_araci.sh --tui    : Terminal Arayuzu (whiptail) ile acar"
		echo " ./ag_tanilama_araci.sh --gui    : Grafik Arayuz (Zenity/YAD) ile acar"
		echo " ./ag_tanilama_araci.sh --yardim : Hangi komutun ne ise yaradigini anlatan bu mesaji gosterir"
}

case "$1" in
	    --cli)
		log_bilgi "Uygulama CLI kipinde baslatildi."
		if ! bagimlilik_kontrolu; then
			exit 1
		fi
		echo "CLI secildi. (Hedef sayisi: ${#hedefler[@]}, Zaman asimi: ${zaman_asimi} saniye)"
		;;
	        --tui)
		echo "TUI secildi."
		;;
	        --gui)
	    	echo "GUI secildi"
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
