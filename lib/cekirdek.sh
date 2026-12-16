#!/usr/bin/env bash

log_bilgi() {
	local mesaj="$1"
	local zaman
	local betik_dizini="${BETIK_DIZINI:-.}"
	local log_dosyasi="${LOG_DOSYASI:-logs/islem.log}"
	zaman="$(date "+%Y-%m-%d %H:%M:%S")"

	mkdir -p "$(dirname "$betik_dizini/$log_dosyasi")"
	echo "[$zaman] Bilgi: $mesaj" >> "$betik_dizini/$log_dosyasi"
}

log_hata() {
	local mesaj="$1"
	local zaman
	local betik_dizini="${BETIK_DIZINI:-.}"
	local log_dosyasi="${LOG_DOSYASI:-logs/islem.log}"
	local hata_dosyasi="${HATA_DOSYASI:-logs/hata.log}"
	zaman="$(date "+%Y-%m-%d %H:%M:%S")"

	mkdir -p "$(dirname "$betik_dizini/$hata_dosyasi")" "$(dirname "$betik_dizini/$log_dosyasi")"

	echo "[$zaman] Hata: $mesaj" >&2
	echo "[$zaman] Hata: $mesaj" 2>> "$betik_dizini/$hata_dosyasi" >&2
	echo "[$zaman] Hata: $mesaj" >> "$betik_dizini/$log_dosyasi"
}

bagimlilik_kontrolu() {
	local gerekli_araclar=("ip" "ping" "dig" "nc" "ss")
	local eksik_araclar=()
	local arac

	log_bilgi "Sistem bagimliliklari kontrol ediliyor.."

	for arac in "${gerekli_araclar[@]}"; do
		if ! command -v "$arac" >/dev/null 2>&1; then
			eksik_araclar+=("$arac")
		fi
	done

	if [[ ${#eksik_araclar[@]} -gt 0 ]]; then
		log_hata "Eksik araclar: ${eksik_araclar[*]}"
		echo "Cozum: sudo apt install iproute2 iputils-ping dnsutils netcat-openbsd" >&2
		return 1
	fi

	log_bilgi "Tum gerekli araclar hazir"
	return 0
}

