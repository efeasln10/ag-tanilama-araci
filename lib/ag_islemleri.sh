#!/usr/bin/env bash

yerel_ag_bilgisi() {
	local ip_bilgisi
	local ag_gecidi
	local dns_sunuculari

	
log_bilgi "Yerel ag bilgileri toplaniyor.."

ip_bilgisi="$(ip -4 -o addr show | grep -Ev '^[0-9]+:[[:space:]]+lo\b' | awk '{print " - " $2 ": " $4}')"
	if [[ -z "$ip_bilgisi" ]]; then
		ip_bilgisi=" - Aktif IPv4 arayuzu bulunamadi"
	fi

	ag_gecidi="$(ip route show default | awk '/^default/ {print $3 " (Arayuz: " $5 ")"}')"
	if [[ -z "$ag_gecidi" ]]; then
		ag_gecidi="Varsayilan ag gecidi bulunamadi"
	fi

	
	if [[ -r /etc/resolv.conf ]]; then
		dns_sunuculari="$(grep -E '^[[:space:]]*nameserver[[:space:]]+' /etc/resolv.conf | awk '{print $2}' | paste -sd ',' -)"
	fi

	if [[ -z "$dns_sunuculari" ]]; then
		dns_sunuculari="DNS sunucusu bulunamadi"
	fi


echo "--- Yerel Ag Bilgileri ---"
echo "IP Adresleri:"
echo "$ip_bilgisi"
echo "Varsayilan Ag Gecidi: $ag_gecidi"
echo "DNS Sunuculari      : $dns_sunuculari"

log_bilgi "Yerel ag bilgileri okundu."

return 0
}

ping_kontrolu() {
	local hedef="$1"
	local sure="${zaman_asimi:-2}"
	local esik_ms="${ping_uyari_ms:-100}"
	local ping_cikti
	local gecikme_ms
	local kalite

	if [[ -z "$hedef" ]]; then
		log_hata "Ping kontrolu icin hedef belirtilmedi."
		return 1
	fi

	if ping_cikti="$(LC_ALL=C ping -c 1 -W "$sure" "$hedef" 2>/dev/null)"; then
		gecikme_ms="$(echo "$ping_cikti" | grep -oE 'time=[0-9]+(\.[0-9]+)?' | head -n 1 | cut -d'=' -f2)"
		if [[ -n "$gecikme_ms" ]]; then
			kalite="$(awk -v ms="$gecikme_ms" -v esik="$esik_ms" 'BEGIN {
				if (ms + 0 > esik + 0) print "YAVAS";
				else if (ms + 0 > (esik / 2)) print "ORTA";
				else print "IYI";
			}')"
			echo "${gecikme_ms} ms - ${kalite}"
		fi
		return 0
	fi

	return 1
}

dns_kontrolu() {
	local hedef="$1"
	local sure="${zaman_asimi:-2}"
	local sonuc

	if [[ -z "$hedef" ]]; then
		log_hata "DNS kontrolu icin hedef belirtilmedi."
		return 1
	fi

	# Hedef zaten IPv4 adresi ise DNS cozumlemesini atla (cikis kodu 2: atlandi)
	if [[ "$hedef" =~ ^([0-9]{1,3}\.){3}[0-9]{1,3}$ ]]; then
		echo "ATLANDI (Zaten IP adresi)"
		return 2
	fi

	sonuc="$(dig +short +time="$sure" +tries=1 A "$hedef" 2>/dev/null | grep -E '^[0-9]+\.[0-9]+\.[0-9]+\.[0-9]+$' | head -n 1)"

	if [[ -n "$sonuc" ]]; then
		echo "$sonuc"
		return 0
	fi

	return 1
}

port_kontrolu() {
	local hedef="$1"
	local port="$2"
	local sure="${zaman_asimi:-2}"

	if [[ -z "$hedef" || -z "$port" ]]; then
		log_hata "Port kontrolu icin hedef ve port belirtilmelidir."
		return 1
	fi

	if nc -z -w "$sure" "$hedef" "$port" >/dev/null 2>&1; then
		return 0
	fi

	return 1
}

# shellcheck disable=SC2154
tek_hedef_kontrol() {
	local hedef="$1"
	local port
	local ping_detay
	local dns_sonucu
	local dns_durum
	local port_sonuclari

	if [[ -z "$hedef" ]]; then
		log_hata "Kontrol edilecek hedef belirtilmedi."
		return 1
	fi

	if [[ ! "$hedef" =~ ^[a-zA-Z0-9._-]+$ ]]; then
		log_hata "Gecersiz hedef formati: '$hedef'"
		echo "Hata: Gecersiz hedef formati ('$hedef')." >&2
		return 1
	fi

	echo "Hedef: $hedef"

	if ping_detay="$(ping_kontrolu "$hedef")"; then
		if [[ -n "$ping_detay" ]]; then
			echo "  Ping : BASARILI ($ping_detay)"
			log_bilgi "Ping basarili: $hedef ($ping_detay)"
		else
			echo "  Ping : BASARILI"
			log_bilgi "Ping basarili: $hedef"
		fi
	else
		echo "  Ping : BASARISIZ"
		log_bilgi "Ping basarisiz: $hedef"
	fi

	dns_sonucu="$(dns_kontrolu "$hedef")"
	dns_durum=$?

	if [[ $dns_durum -eq 0 ]]; then
		echo "  DNS  : BASARILI ($dns_sonucu)"
		log_bilgi "DNS cozumleme basarili: $hedef -> $dns_sonucu"
	elif [[ $dns_durum -eq 2 ]]; then
		echo "  DNS  : $dns_sonucu"
		log_bilgi "DNS kontrolu atlandi (IP adresi): $hedef"
	else
		echo "  DNS  : BASARISIZ"
		log_bilgi "DNS cozumleme basarisiz: $hedef"
	fi

	port_sonuclari=""
	for port in "${portlar[@]}"; do
		if port_kontrolu "$hedef" "$port"; then
			port_sonuclari+="${port}:ACIK "
			log_bilgi "Port acik: $hedef:$port"
		else
			port_sonuclari+="${port}:KAPALI "
			log_bilgi "Port kapali: $hedef:$port"
		fi
	done

	echo "  Port : ${port_sonuclari:-Kontrol edilecek port yok}"
	return 0
}

# shellcheck disable=SC2154
sunucu_kontrolleri() {
	local hedef

	if [[ ${#hedefler[@]} -eq 0 ]]; then
		log_hata "Kontrol edilecek hedef listesi bos."
		return 1
	fi

	log_bilgi "Sunucu erisilebilirlik, DNS ve port kontrolleri baslatiliyor.."
	echo ""
	echo "--- Sunucu Kontrolleri ---"

	for hedef in "${hedefler[@]}"; do
		tek_hedef_kontrol "$hedef"
	done

	log_bilgi "Sunucu kontrolleri tamamlandi."
	return 0
}

dinlenen_portlar() {
	local port_listesi

	log_bilgi "Dinlenen portlar ve kullanan programlar listeleniyor.."
	echo ""
	echo "--- Dinlenen Portlar ---"

	if [[ $EUID -ne 0 ]]; then
		echo "Uyari: Root yetkisi olmadan calistirildi; bazi sistem servislerinin program adlari gorunmeyebilir."
		log_bilgi "Uyari: dinlenen_portlar root yetkisi olmadan calistirildi."
	fi

	if ! port_listesi="$(ss -tulnpH 2>/dev/null | awk '
		{
			proto = toupper($1)
			adres = $5
			prog = "Bilinmiyor (yetki gerekli)"
			if ($7 ~ /users:/) {
				isim = $7
				pid = $7
				sub(/.*\(\("/, "", isim)
				sub(/".*/, "", isim)
				sub(/.*pid=/, "", pid)
				sub(/,.*/, "", pid)
				if (isim != "") {
					prog = isim " (PID: " pid ")"
				}
			}
			printf "  %-5s %-34s %s\n", proto, adres, prog
		}
	' | sort -u)"; then
		log_hata "Dinlenen portlar okunamadi."
		return 1
	fi

	if [[ -z "$port_listesi" ]]; then
		echo "  Dinlenen port bulunamadi."
	else
		printf "  %-5s %-34s %s\n" "PROTO" "YEREL ADRES:PORT" "PROGRAM"
		echo "$port_listesi"
	fi

	log_bilgi "Dinlenen portlar listelendi."
	return 0
}
