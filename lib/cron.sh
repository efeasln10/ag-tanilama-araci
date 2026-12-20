#!/usr/bin/env bash

CRON_ETIKETI="# AG_TANILAMA_RAPOR"

cron_araci_kontrol() {
	if ! command -v crontab >/dev/null 2>&1; then
		log_hata "crontab komutu bulunamadi."
		echo "Cozum: sudo apt install cron" >&2
		return 1
	fi
	return 0
}

cron_durum() {
	local kayit

	if ! cron_araci_kontrol; then
		return 1
	fi

	kayit="$(crontab -l 2>/dev/null | grep -F "$CRON_ETIKETI" || true)"

	if [[ -n "$kayit" ]]; then
		echo "Cron gorevi AKTIF:"
		echo "  $kayit"
		return 0
	fi

	echo "Cron gorevi PASIF (tanimli zamanlanmis rapor gorevi yok)."
	return 1
}

cron_ekle() {
	local zaman_ifadesi="${1:-0 * * * *}"
	local betik_dizini="${BETIK_DIZINI:-.}"
	local log_dosyasi="${LOG_DOSYASI:-logs/islem.log}"
	local hata_dosyasi="${HATA_DOSYASI:-logs/hata.log}"
	local mevcut_cron
	local yeni_satir

	if ! cron_araci_kontrol; then
		return 1
	fi

	# 5 alanli temel cron ifadesi dogrulamasi (dakika saat gun ay haftanin_gunu)
	if [[ ! "$zaman_ifadesi" =~ ^([0-9*/,-]+[[:space:]]+){4}[0-9*/,-]+$ ]]; then
		log_hata "Gecersiz cron zaman ifadesi: '$zaman_ifadesi'"
		echo "Ornek kullanim: \"0 * * * *\" (her saat basi) veya \"*/30 * * * *\" (30 dakikada bir)" >&2
		return 1
	fi

	mevcut_cron="$(crontab -l 2>/dev/null | grep -vF "$CRON_ETIKETI" || true)"
	yeni_satir="$zaman_ifadesi \"$betik_dizini/ag_tanilama_araci.sh\" --rapor >> \"$betik_dizini/$log_dosyasi\" 2>> \"$betik_dizini/$hata_dosyasi\" $CRON_ETIKETI"

	if [[ -n "$mevcut_cron" ]]; then
		printf '%s\n%s\n' "$mevcut_cron" "$yeni_satir" | crontab -
	else
		printf '%s\n' "$yeni_satir" | crontab -
	fi

	log_bilgi "Cron gorevi eklendi/guncellendi: $zaman_ifadesi"
	echo "Cron gorevi basariyla eklendi ($zaman_ifadesi)."
	return 0
}

cron_kaldir() {
	local mevcut_cron
	local filtrelenmis_cron

	if ! cron_araci_kontrol; then
		return 1
	fi

	mevcut_cron="$(crontab -l 2>/dev/null || true)"

	if ! grep -qF "$CRON_ETIKETI" <<< "$mevcut_cron"; then
		echo "Kaldirilacak bir cron gorevi bulunamadi."
		return 0
	fi

	filtrelenmis_cron="$(grep -vF "$CRON_ETIKETI" <<< "$mevcut_cron" || true)"

	if [[ -n "$filtrelenmis_cron" ]]; then
		printf '%s\n' "$filtrelenmis_cron" | crontab -
	else
		crontab -r 2>/dev/null || true
	fi

	log_bilgi "Cron gorevi crontab'dan kaldirildi."
	echo "Cron gorevi basariyla kaldirildi."
	return 0
}
