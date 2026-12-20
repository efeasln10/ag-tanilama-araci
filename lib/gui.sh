#!/usr/bin/env bash

gui_metin_goster() {
	local baslik="$1"
	local icerik="$2"
	local gecici_dosya

	gecici_dosya="$(mktemp)"
	printf '%s\n' "$icerik" > "$gecici_dosya"
	zenity --text-info \
		--title="$baslik" \
		--filename="$gecici_dosya" \
		--width=780 --height=520 \
		--font="Monospace 10" 2>/dev/null || true
	rm -f "$gecici_dosya"
}

gui_dosya_goster() {
	local baslik="$1"
	local dosya_yolu="$2"

	zenity --text-info \
		--title="$baslik" \
		--filename="$dosya_yolu" \
		--width=780 --height=540 \
		--font="Monospace 10" 2>/dev/null || true
}

gui_cron_menusu() {
	local secim
	local durum_metni
	local zaman_secim
	local cron_ifadesi
	local islem_sonucu

	while true; do
		secim="$(zenity --list \
			--title="Cron Zamanlama Yonetimi" \
			--text="Yapmak istediginiz cron islemini secin:" \
			--width=520 --height=300 \
			--column="No" --column="Islem" \
			"1" "Cron durumunu goruntule" \
			"2" "Otomatik rapor gorevi ekle / guncelle" \
			"3" "Otomatik rapor gorevini kaldir" \
			"4" "Ana menuye don" 2>/dev/null)" || return 0

		case "$secim" in
			1)
				durum_metni="$(cron_durum 2>&1 || true)"
				zenity --info --title="Cron Durumu" --text="$durum_metni" --width=500 2>/dev/null || true
				;;
			2)
				zaman_secim="$(zenity --list --radiolist \
					--title="Rapor Sikligi Secin" \
					--text="Otomatik rapor ne siklikla olusturulsun?" \
					--width=520 --height=300 \
					--column="Sec" --column="No" --column="Siklik" \
					FALSE "1" "Her 15 dakikada bir (*/15 * * * *)" \
					TRUE  "2" "Her saat basi (0 * * * *)" \
					FALSE "3" "Her gun saat 09:00 (0 9 * * *)" \
					FALSE "4" "Ozel cron ifadesi gir" 2>/dev/null)" || continue

				case "$zaman_secim" in
					1) cron_ifadesi="*/15 * * * *" ;;
					2) cron_ifadesi="0 * * * *" ;;
					3) cron_ifadesi="0 9 * * *" ;;
					4)
						cron_ifadesi="$(zenity --entry \
							--title="Ozel Cron Ifadesi" \
							--text="5 alanli cron ifadesini girin (orn: */30 * * * *):" \
							--entry-text="0 * * * *" \
							--width=460 2>/dev/null)" || continue
						;;
					*) continue ;;
				esac

				if islem_sonucu="$(cron_ekle "$cron_ifadesi" 2>&1)"; then
					zenity --info --title="Basarili" --text="$islem_sonucu" --width=460 2>/dev/null || true
				else
					zenity --error --title="Hata" --text="$islem_sonucu" --width=460 2>/dev/null || true
				fi
				;;
			3)
				if zenity --question \
					--title="Onay" \
					--text="Zamanlanmis otomatik rapor gorevini kaldirmak istiyor musunuz?" \
					--width=460 2>/dev/null; then
					islem_sonucu="$(cron_kaldir 2>&1 || true)"
					zenity --info --title="Cron Kaldirma" --text="$islem_sonucu" --width=460 2>/dev/null || true
				fi
				;;
			4|"")
				return 0
				;;
		esac
	done
}

gui_gecmis_raporlar() {
	local betik_dizini="${BETIK_DIZINI:-.}"
	local rapor_dizini="${RAPOR_DIZINI:-reports}"
	local tam_rapor_dizini="$betik_dizini/$rapor_dizini"
	local secilen_dosya

	if [[ ! -d "$tam_rapor_dizini" ]] || ! compgen -G "$tam_rapor_dizini/*.txt" >/dev/null; then
		zenity --info --title="Kayitli Raporlar" \
			--text="Henuz olusturulmus bir rapor bulunamadi." \
			--width=420 2>/dev/null || true
		return 0
	fi

	secilen_dosya="$(zenity --file-selection \
		--title="Goruntulenecek Raporu Secin" \
		--filename="$tam_rapor_dizini/" \
		--file-filter="Rapor Dosyalari (*.txt) | *.txt" 2>/dev/null)" || return 0

	if [[ -f "$secilen_dosya" ]]; then
		gui_dosya_goster "Rapor: $(basename "$secilen_dosya")" "$secilen_dosya"
	fi
}

# shellcheck disable=SC2154
gui_hedef_menusu() {
	local secim
	local yeni_hedef
	local silinecek
	local islem_sonucu

	while true; do
		secim="$(zenity --list \
			--title="Hedef Listesi Yonetimi" \
			--text="Yapmak istediginiz islemi secin:" \
			--width=520 --height=300 \
			--column="No" --column="Islem" \
			"1" "Mevcut ayarlari ve hedefleri goruntule" \
			"2" "Listeye yeni hedef ekle" \
			"3" "Listeden hedef sil" \
			"4" "Ana menuye don" 2>/dev/null)" || return 0

		case "$secim" in
			1)
				islem_sonucu="$(ayar_ozeti_goster)"
				gui_metin_goster "Mevcut Ayarlar ve Hedefler" "$islem_sonucu"
				;;
			2)
				yeni_hedef="$(zenity --entry \
					--title="Yeni Hedef Ekle" \
					--text="Eklenecek IP adresi veya alan adini girin (orn: pardus.org.tr):" \
					--width=460 2>/dev/null)" || continue
				if islem_sonucu="$(hedef_ekle "$yeni_hedef" 2>&1)"; then
					zenity --info --title="Basarili" --text="$islem_sonucu" --width=420 2>/dev/null || true
				else
					zenity --error --title="Hata" --text="$islem_sonucu" --width=460 2>/dev/null || true
				fi
				;;
			3)
				silinecek="$(zenity --list \
					--title="Hedef Sil" \
					--text="Listeden silmek istediginiz hedefi secin:" \
					--width=460 --height=320 \
					--column="Hedef" \
					"${hedefler[@]}" 2>/dev/null)" || continue
				if islem_sonucu="$(hedef_sil "$silinecek" 2>&1)"; then
					zenity --info --title="Basarili" --text="$islem_sonucu" --width=420 2>/dev/null || true
				else
					zenity --error --title="Hata" --text="$islem_sonucu" --width=460 2>/dev/null || true
				fi
				;;
			4|"")
				return 0
				;;
		esac
	done
}

gui_baslat() {
	local secim
	local cikti
	local gecici_cikti
	local gecici_durum
	local rapor_dosyasi
	local ozel_hedef

	if ! command -v zenity >/dev/null 2>&1; then
		log_hata "GUI kipi icin zenity bulunamadi."
		echo "Cozum: sudo apt install zenity" >&2
		return 1
	fi

	if [[ -z "${DISPLAY:-}" && -z "${WAYLAND_DISPLAY:-}" ]]; then
		log_hata "Grafik ekran ortami (DISPLAY/WAYLAND_DISPLAY) bulunamadi."
		echo "Hata: GUI kipi yalnizca masaustu (grafik) ortaminda calistirilabilir." >&2
		return 1
	fi

	log_bilgi "Uygulama GUI kipinde baslatildi."

	if ! bagimlilik_kontrolu; then
		zenity --error --title="Eksik Bagimlilik" \
			--text="Gerekli ag araclarindan bazilari eksik. Ayrintilar icin logs/hata.log dosyasina bakin." \
			--width=480 2>/dev/null || true
		return 1
	fi

	while true; do
		secim="$(zenity --list \
			--title="Ag Tanilama Araci (GUI)" \
			--text="Yapmak istediginiz islemi secin:" \
			--width=560 --height=430 \
			--column="No" --column="Islem" \
			"1" "Yerel Ag Bilgileri (IP, Ag Gecidi, DNS)" \
			"2" "Sunucu Kontrolleri (Ping, DNS, Port)" \
			"3" "Ozel Hedef Test Et (Tekil Kontrol)" \
			"4" "Dinlenen Portlar ve Programlar" \
			"5" "Ozet Rapor Olustur ve Goruntule" \
			"6" "Kayitli Raporlari Incele" \
			"7" "Hedef Listesini Goruntule / Guncelle" \
			"8" "Cron Zamanlama Yonetimi" \
			"9" "Cikis" 2>/dev/null)" || break

		case "$secim" in
			1)
				cikti="$(yerel_ag_bilgisi 2>&1)"
				gui_metin_goster "Yerel Ag Bilgileri" "$cikti"
				;;
			2)
				gecici_cikti="$(mktemp)"
				(
					sunucu_kontrolleri > "$gecici_cikti" 2>&1
				) | zenity --progress \
					--title="Lutfen Bekleyin" \
					--text="Sunucu erisilebilirlik, DNS ve port kontrolleri yapiliyor..." \
					--pulsate --auto-close --no-cancel --width=440 2>/dev/null || true
				gui_dosya_goster "Sunucu Kontrolleri" "$gecici_cikti"
				rm -f "$gecici_cikti"
				;;
			3)
				ozel_hedef="$(zenity --entry \
					--title="Ozel Hedef Test Et" \
					--text="Test edilecek IP veya alan adini girin (orn: pardus.org.tr):" \
					--width=460 2>/dev/null)" || continue
				gecici_cikti="$(mktemp)"
				(
					tek_hedef_kontrol "$ozel_hedef" > "$gecici_cikti" 2>&1
				) | zenity --progress \
					--title="Lutfen Bekleyin" \
					--text="'$ozel_hedef' icin ping, DNS ve port kontrolleri yapiliyor..." \
					--pulsate --auto-close --no-cancel --width=440 2>/dev/null || true
				gui_dosya_goster "Tekil Hedef Sonucu: $ozel_hedef" "$gecici_cikti"
				rm -f "$gecici_cikti"
				;;
			4)
				cikti="$(dinlenen_portlar 2>&1)"
				gui_metin_goster "Dinlenen Portlar" "$cikti"
				;;
			5)
				gecici_cikti="$(mktemp)"
				gecici_durum="$(mktemp)"
				(
					if rapor_olustur > "$gecici_cikti" 2>&1; then
						echo "0" > "$gecici_durum"
					else
						echo "1" > "$gecici_durum"
					fi
				) | zenity --progress \
					--title="Lutfen Bekleyin" \
					--text="Ag tanilama raporu olusturuluyor..." \
					--pulsate --auto-close --no-cancel --width=440 2>/dev/null || true

				if [[ "$(cat "$gecici_durum")" == "0" ]]; then
					rapor_dosyasi="$(tail -n 1 "$gecici_cikti")"
					zenity --info --title="Rapor Olusturuldu" \
						--text="Rapor basariyla kaydedildi:\n$rapor_dosyasi" \
						--width=520 2>/dev/null || true
					gui_dosya_goster "Ag Tanilama Ozet Raporu" "$rapor_dosyasi"
				else
					zenity --error --title="Hata" \
						--text="Rapor olusturulamadi:\n$(cat "$gecici_cikti")" \
						--width=520 2>/dev/null || true
				fi
				rm -f "$gecici_cikti" "$gecici_durum"
				;;
			6)
				gui_gecmis_raporlar
				;;
			7)
				gui_hedef_menusu
				;;
			8)
				gui_cron_menusu
				;;
			9|"")
				break
				;;
		esac
	done

	log_bilgi "GUI kipi sonlandirildi."
	return 0
}
