#!/usr/bin/env bash

rapor_olustur() {
	local betik_dizini="${BETIK_DIZINI:-.}"
	local rapor_dizini="${RAPOR_DIZINI:-reports}"
	local tam_rapor_dizini="$betik_dizini/$rapor_dizini"
	local zaman_damgasi
	local dosya_zamani
	local rapor_dosyasi
	local yerel_cikti
	local sunucu_cikti
	local port_cikti
	local ping_basarili ping_basarisiz
	local dns_basarili dns_basarisiz dns_atlandi
	local port_acik port_kapali
	local toplam_basarili toplam_basarisiz genel_durum

	zaman_damgasi="$(date "+%Y-%m-%d %H:%M:%S")"
	dosya_zamani="$(date "+%Y-%m-%d_%H-%M-%S")"
	rapor_dosyasi="$tam_rapor_dizini/ag_raporu_${dosya_zamani}.txt"

	mkdir -p "$tam_rapor_dizini"
	log_bilgi "Ag tanilama raporu olusturuluyor: $rapor_dosyasi"

	if ! yerel_cikti="$(yerel_ag_bilgisi)"; then
		log_hata "Rapor icin yerel ag bilgisi alinamadi."
		return 1
	fi

	if ! sunucu_cikti="$(sunucu_kontrolleri)"; then
		log_hata "Rapor icin sunucu kontrolleri yapilamadi."
		return 1
	fi

	if ! port_cikti="$(dinlenen_portlar)"; then
		log_hata "Rapor icin dinlenen portlar alinamadi."
		return 1
	fi

	ping_basarili="$(grep -c "Ping : BASARILI" <<< "$sunucu_cikti" || true)"
	ping_basarisiz="$(grep -c "Ping : BASARISIZ" <<< "$sunucu_cikti" || true)"
	dns_basarili="$(grep -c "DNS  : BASARILI" <<< "$sunucu_cikti" || true)"
	dns_basarisiz="$(grep -c "DNS  : BASARISIZ" <<< "$sunucu_cikti" || true)"
	dns_atlandi="$(grep -c "DNS  : ATLANDI" <<< "$sunucu_cikti" || true)"
	port_acik="$(grep -oE '[0-9]+:ACIK' <<< "$sunucu_cikti" | wc -l)"
	port_kapali="$(grep -oE '[0-9]+:KAPALI' <<< "$sunucu_cikti" | wc -l)"

	toplam_basarili=$((ping_basarili + dns_basarili + port_acik))
	toplam_basarisiz=$((ping_basarisiz + dns_basarisiz + port_kapali))

	if [[ $toplam_basarisiz -eq 0 ]]; then
		genel_durum="BASARILI"
	elif [[ $toplam_basarili -gt 0 ]]; then
		genel_durum="KISMEN BASARILI"
	else
		genel_durum="BASARISIZ"
	fi

	{
		echo "=============================================="
		echo "          AG TANILAMA OZET RAPORU"
		echo "=============================================="
		echo "Tarih/Saat : $zaman_damgasi"
		echo "Bilgisayar : $(hostname)"
		echo "Kullanici  : $(whoami)"
		echo "=============================================="
		echo ""
		echo "--- KONTROL OZETI (BASARILI / BASARISIZ) ---"
		printf "  %-14s : %d BASARILI, %d BASARISIZ\n" "Ping" "$ping_basarili" "$ping_basarisiz"
		printf "  %-14s : %d BASARILI, %d BASARISIZ (%d ATLANDI)\n" "DNS Cozumleme" "$dns_basarili" "$dns_basarisiz" "$dns_atlandi"
		printf "  %-14s : %d ACIK (BASARILI), %d KAPALI (BASARISIZ)\n" "Port Kontrolu" "$port_acik" "$port_kapali"
		echo "----------------------------------------------"
		printf "  %-14s : %d BASARILI, %d BASARISIZ\n" "TOPLAM" "$toplam_basarili" "$toplam_basarisiz"
		printf "  %-14s : %s\n" "GENEL DURUM" "$genel_durum"
		echo ""
		echo "$yerel_cikti"
		echo "$sunucu_cikti"
		echo "$port_cikti"
	} > "$rapor_dosyasi"

	log_bilgi "Rapor basariyla kaydedildi: $rapor_dosyasi (Durum: $genel_durum)"
	echo "$rapor_dosyasi"
	return 0
}
