#!/usr/bin/env bash

tui_metin_goster() {
	local baslik="$1"
	local icerik="$2"
	local gecici_dosya

	gecici_dosya="$(mktemp)"
	printf '%s\n' "$icerik" > "$gecici_dosya"
	whiptail --title "$baslik" --scrolltext --textbox "$gecici_dosya" 22 78
	rm -f "$gecici_dosya"
}

tui_cron_menusu() {
	local secim
	local durum_metni
	local zaman_secim
	local cron_ifadesi
	local islem_sonucu

	while true; do
		secim="$(whiptail --title "Cron Zamanlama Yonetimi" \
			--menu "Yapmak istediginiz cron islemini secin:" 15 65 4 \
			"1" "Cron durumunu goruntule" \
			"2" "Otomatik rapor gorevi ekle / guncelle" \
			"3" "Otomatik rapor gorevini kaldir" \
			"4" "Ana menuye don" \
			3>&1 1>&2 2>&3)" || return 0

		case "$secim" in
			1)
				durum_metni="$(cron_durum 2>&1 || true)"
				whiptail --title "Cron Durumu" --msgbox "$durum_metni" 12 72
				;;
			2)
				zaman_secim="$(whiptail --title "Rapor Sikligi Secin" \
					--menu "Otomatik rapor ne siklikla olusturulsun?" 15 65 4 \
					"1" "Her 15 dakikada bir (*/15 * * * *)" \
					"2" "Her saat basi (0 * * * *)" \
					"3" "Her gun saat 09:00 (0 9 * * *)" \
					"4" "Ozel cron ifadesi gir" \
					3>&1 1>&2 2>&3)" || continue

				case "$zaman_secim" in
					1) cron_ifadesi="*/15 * * * *" ;;
					2) cron_ifadesi="0 * * * *" ;;
					3) cron_ifadesi="0 9 * * *" ;;
					4)
						cron_ifadesi="$(whiptail --title "Ozel Cron Ifadesi" \
							--inputbox "5 alanli cron ifadesini girin (orn: */30 * * * *):" 10 65 "0 * * * *" \
							3>&1 1>&2 2>&3)" || continue
						;;
				esac

				if islem_sonucu="$(cron_ekle "$cron_ifadesi" 2>&1)"; then
					whiptail --title "Basarili" --msgbox "$islem_sonucu" 10 65
				else
					whiptail --title "Hata" --msgbox "$islem_sonucu" 12 65
				fi
				;;
			3)
				if whiptail --title "Onay" --yesno "Zamanlanmis otomatik rapor gorevini kaldirmak istiyor musunuz?" 10 65; then
					islem_sonucu="$(cron_kaldir 2>&1 || true)"
					whiptail --title "Cron Kaldirma" --msgbox "$islem_sonucu" 10 65
				fi
				;;
			4)
				return 0
				;;
		esac
	done
}

# shellcheck disable=SC2154
tui_hedef_menusu() {
	local secim
	local yeni_hedef
	local silinecek
	local islem_sonucu
	local menu_ogeleri=()
	local hedef

	while true; do
		secim="$(whiptail --title "Hedef Listesi Yonetimi" \
			--menu "Yapmak istediginiz islemi secin:" 15 65 4 \
			"1" "Mevcut ayarlari ve hedefleri goruntule" \
			"2" "Listeye yeni hedef ekle" \
			"3" "Listeden hedef sil" \
			"4" "Ana menuye don" \
			3>&1 1>&2 2>&3)" || return 0

		case "$secim" in
			1)
				islem_sonucu="$(ayar_ozeti_goster)"
				tui_metin_goster "Mevcut Ayarlar ve Hedefler" "$islem_sonucu"
				;;
			2)
				yeni_hedef="$(whiptail --title "Yeni Hedef Ekle" \
					--inputbox "Eklenecek IP adresi veya alan adini girin (orn: pardus.org.tr):" 10 65 \
					3>&1 1>&2 2>&3)" || continue
				if islem_sonucu="$(hedef_ekle "$yeni_hedef" 2>&1)"; then
					whiptail --title "Basarili" --msgbox "$islem_sonucu" 10 60
				else
					whiptail --title "Hata" --msgbox "$islem_sonucu" 10 65
				fi
				;;
			3)
				menu_ogeleri=()
				for hedef in "${hedefler[@]}"; do
					menu_ogeleri+=("$hedef" "Hedefi listeden kaldir")
				done
				silinecek="$(whiptail --title "Hedef Sil" \
					--menu "Silmek istediginiz hedefi secin:" 16 65 6 \
					"${menu_ogeleri[@]}" \
					3>&1 1>&2 2>&3)" || continue
				if islem_sonucu="$(hedef_sil "$silinecek" 2>&1)"; then
					whiptail --title "Basarili" --msgbox "$islem_sonucu" 10 60
				else
					whiptail --title "Hata" --msgbox "$islem_sonucu" 10 65
				fi
				;;
			4)
				return 0
				;;
		esac
	done
}

tui_baslat() {
	local secim
	local cikti
	local rapor_dosyasi
	local ozel_hedef

	if ! command -v whiptail >/dev/null 2>&1; then
		log_hata "TUI kipi icin whiptail bulunamadi."
		echo "Cozum: sudo apt install whiptail" >&2
		return 1
	fi

	log_bilgi "Uygulama TUI kipinde baslatildi."

	if ! bagimlilik_kontrolu; then
		whiptail --title "Eksik Bagimlilik" \
			--msgbox "Gerekli ag araclarindan bazilari eksik. Ayrintilar icin logs/hata.log dosyasina bakin." 10 65
		return 1
	fi

	while true; do
		secim="$(whiptail --title "Ag Tanilama Araci (TUI)" \
			--menu "Bir islem secin:" 20 70 8 \
			"1" "Yerel Ag Bilgileri (IP, Ag Gecidi, DNS)" \
			"2" "Sunucu Kontrolleri (Ping, DNS, Port)" \
			"3" "Ozel Hedef Test Et (Tekil Kontrol)" \
			"4" "Dinlenen Portlar ve Programlar" \
			"5" "Ozet Rapor Olustur ve Goruntule" \
			"6" "Hedef Listesini Goruntule / Guncelle" \
			"7" "Cron Zamanlama Yonetimi" \
			"8" "Cikis" \
			3>&1 1>&2 2>&3)" || break

		case "$secim" in
			1)
				cikti="$(yerel_ag_bilgisi 2>&1)"
				tui_metin_goster "Yerel Ag Bilgileri" "$cikti"
				;;
			2)
				whiptail --title "Lutfen Bekleyin" --infobox "Sunucu erisilebilirlik, DNS ve port kontrolleri yapiliyor..." 8 65
				cikti="$(sunucu_kontrolleri 2>&1)"
				tui_metin_goster "Sunucu Kontrolleri" "$cikti"
				;;
			3)
				ozel_hedef="$(whiptail --title "Ozel Hedef Test Et" \
					--inputbox "Test edilecek IP veya alan adini girin (orn: pardus.org.tr):" 10 65 \
					3>&1 1>&2 2>&3)" || continue
				whiptail --title "Lutfen Bekleyin" --infobox "'$ozel_hedef' icin ping, DNS ve port kontrolleri yapiliyor..." 8 65
				cikti="$(tek_hedef_kontrol "$ozel_hedef" 2>&1)"
				tui_metin_goster "Tekil Hedef Sonucu: $ozel_hedef" "$cikti"
				;;
			4)
				cikti="$(dinlenen_portlar 2>&1)"
				tui_metin_goster "Dinlenen Portlar" "$cikti"
				;;
			5)
				whiptail --title "Lutfen Bekleyin" --infobox "Ag tanilama raporu hazirlaniyor..." 8 65
				if rapor_dosyasi="$(rapor_olustur 2>&1)"; then
					whiptail --title "Rapor Olusturuldu" --msgbox "Rapor kaydedildi:\n$rapor_dosyasi" 10 72
					whiptail --title "Ag Tanilama Raporu" --scrolltext --textbox "$rapor_dosyasi" 22 78
				else
					whiptail --title "Hata" --msgbox "Rapor olusturulamadi:\n$rapor_dosyasi" 12 72
				fi
				;;
			6)
				tui_hedef_menusu
				;;
			7)
				tui_cron_menusu
				;;
			8)
				break
				;;
		esac
	done

	log_bilgi "TUI kipi sonlandirildi."
	return 0
}
