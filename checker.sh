#!/bin/bash

# Change the working directory to the one storing the file to avoid problems
cd ${0%/*}

# Seconds between checks, failed checks in a row to consider the server down and seconds to wait after taking it over (DNS TTL)
seconds=10
retries=3
ttl=600
failures=0

# Get the private data variables values
source ".private/data.txt" || exit 1
api="https://api.cloudflare.com/client/v4/zones/$zoneid/dns_records"

# Append the given message to the daily log
log() {
	mkdir -p logs
	printf "%s - %s\n" "$(date '+%Y-%m-%d %H:%M:%S')" "$1" >> logs/$(date '+%Y-%m-%d')
}

# Print our public IP, nothing if there's no internet connection
public_ip() {
	local ip=$(curl -4 -sf -m 5 https://api.ipify.org || curl -4 -sf -m 5 https://icanhazip.com)
	[[ $ip =~ ^([0-9]{1,3}\.){3}[0-9]{1,3}$ ]] && echo $ip
}

# Check if the server in the given IP answers the domain web (any answer but a server error)
is_up() {
	local code=$(curl -s -o /dev/null -m 5 -w "%{http_code}" --resolve "$domain:443:$1" "https://$domain")
	[ "$code" -gt 0 ] && [ "$code" -lt 500 ]
}

# Call the Cloudflare API, passing the token so it isn't visible in the process list
cloudflare() {
	printf 'header = "Authorization: Bearer %s"\n' "$apitoken" | curl -s -m 10 -K - -H "Content-Type: application/json" "$@"
}

log "Checker started for $domain"

while true; do
	sleep $seconds

	# Nothing to do without internet connection, being already the server or if the server is up (loopback IPs from /etc/hosts are ignored)
	ip=$(public_ip)
	dns_ip=$(getent ahostsv4 $domain | awk '!/^127\./ { print $1; exit }')
	if [ -z "$ip" ] || [ "$ip" == "$dns_ip" ] || is_up "$dns_ip"; then
		failures=0
		continue
	fi

	# Wait for some failed checks in a row, so a network hiccup doesn't take over the server
	failures=$((failures + 1))
	[ $failures -lt $retries ] && continue
	failures=0

	# Confirm with the Cloudflare DNS record, free of DNS caches, that we aren't the server and it's really down
	read -r id record_ip <<< $(cloudflare "$api?type=A&name=$domain" | jq -r '.result[0] | .id + " " + .content' 2>/dev/null)
	if [ -z "$record_ip" ]; then
		log "Server of $domain seems down, but its DNS record couldn't be read from Cloudflare"
		continue
	fi
	if [ "$ip" == "$record_ip" ] || is_up "$record_ip"; then
		continue
	fi

	# Take over the server pointing the DNS record to our IP
	if cloudflare "$api/$id" -X PATCH -d "{\"content\": \"$ip\"}" | jq -e .success > /dev/null 2>&1; then
		log "Server $record_ip down, DNS of $domain changed to $ip"
		sleep $ttl
	else
		log "Server $record_ip down, but changing the DNS of $domain to $ip failed"
	fi
done
