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

# shellcheck disable=SC2154
ayar_ozeti_goster() {
	local hedef

	echo "--- Mevcut Ayarlar ---"
	echo "Zaman Asimi   : ${zaman_asimi:-2} saniye"
	echo "Ping Uyari    : ${ping_uyari_ms:-100} ms"
	echo "Test Portlari : ${portlar[*]}"
	echo "Hedef Listesi (${#hedefler[@]} adet):"
	for hedef in "${hedefler[@]}"; do
		echo " - $hedef"
	done
	return 0
}

# shellcheck disable=SC2154
hedefleri_kaydet() {
	local betik_dizini="${BETIK_DIZINI:-.}"
	local ayar_dosyasi="$betik_dizini/config/ayarlar.conf"
	local gecici_dosya
	local yeni_satir="hedefler=("
	local hedef

	for hedef in "${hedefler[@]}"; do
		yeni_satir+="\"$hedef\" "
	done
	yeni_satir="${yeni_satir% })"

	gecici_dosya="$(mktemp)"
	awk -v satir="$yeni_satir" '
		/^hedefler=/ { print satir; next }
		{ print }
	' "$ayar_dosyasi" > "$gecici_dosya"
	mv "$gecici_dosya" "$ayar_dosyasi"
	return 0
}

# shellcheck disable=SC2154
hedef_ekle() {
	local yeni_hedef="$1"
	local hedef

	if [[ -z "$yeni_hedef" ]]; then
		log_hata "Eklenecek hedef bos olamaz."
		return 1
	fi

	if [[ ! "$yeni_hedef" =~ ^[a-zA-Z0-9._-]+$ ]]; then
		log_hata "Gecersiz hedef formati: '$yeni_hedef'"
		echo "Yalnizca harf, rakam, nokta, tire ve alt cizgi kullanilabilir." >&2
		return 1
	fi

	for hedef in "${hedefler[@]}"; do
		if [[ "$hedef" == "$yeni_hedef" ]]; then
			echo "Hedef zaten listede mevcut: $yeni_hedef" >&2
			return 1
		fi
	done

	hedefler+=("$yeni_hedef")
	hedefleri_kaydet
	log_bilgi "Yeni hedef eklendi: $yeni_hedef"
	echo "Hedef eklendi: $yeni_hedef"
	return 0
}

# shellcheck disable=SC2154
hedef_sil() {
	local silinecek="$1"
	local yeni_liste=()
	local bulundu=0
	local hedef

	if [[ -z "$silinecek" ]]; then
		log_hata "Silinecek hedef belirtilmedi."
		return 1
	fi

	if [[ ${#hedefler[@]} -le 1 ]]; then
		echo "Hata: Listede en az bir hedef kalmalidir." >&2
		return 1
	fi

	for hedef in "${hedefler[@]}"; do
		if [[ "$hedef" == "$silinecek" ]]; then
			bulundu=1
		else
			yeni_liste+=("$hedef")
		fi
	done

	if [[ $bulundu -eq 0 ]]; then
		echo "Hedef listede bulunamadi: $silinecek" >&2
		return 1
	fi

	hedefler=("${yeni_liste[@]}")
	hedefleri_kaydet
	log_bilgi "Hedef listeden silindi: $silinecek"
	echo "Hedef silindi: $silinecek"
	return 0
}

