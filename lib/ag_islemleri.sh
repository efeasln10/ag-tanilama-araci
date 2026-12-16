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
