#!/bin/sh
# Copyright 2014-2026, uncorp.net
# All rights reserved.
# Use of this source code is governed by a BSD-style license that can be found in the LICENSE file.

# Native messaging host for macOS (and Linux, for testing). Uses only tools that ship with macOS:
# sh, dd, od, head, sed, base64, curl, file and open. No Python needed.
#
# Chrome writes one message to stdin: a 32-bit length in native byte order, then UTF-8 JSON:
#   {"url64":"<base64>","referer64":"<base64>","ua64":"<base64>"}
# The values are base64 so this script never has to parse JSON escapes. It downloads the image to a
# temporary folder, opens it in Photoshop and replies {"ok":true} or {"ok":false,"error":"<code>"}.

PATH=/usr/bin:/bin:/usr/sbin:/sbin
export PATH
umask 077

MAX_BYTES=524288000 # Refuse anything bigger than 500 MB
TIMEOUT=60 # Seconds
DOWNLOAD_ROOT="${TMPDIR:-/tmp}"
DOWNLOAD_ROOT="${DOWNLOAD_ROOT%/}/openwithphotoshop"

# Write one native messaging reply. Error codes are fixed words, so nothing needs JSON escaping.
reply() {
	if [ -n "$1" ]; then
		json="{\"ok\":false,\"error\":\"$1\"}"
	else
		json='{"ok":true}'
	fi
	n=${#json}
	# 32-bit little-endian length (every Mac Chrome runs on, Intel or Apple silicon, is little-endian).
	printf "\\$(printf '%03o' $((n & 255)))\\$(printf '%03o' $(((n >> 8) & 255)))\\000\\000"
	printf '%s' "$json"
}

finish() {
	reply "$1"
	[ -n "$WORK" ] && rm -rf "$WORK"
	# On failure, also remove the download folder so failed attempts leave nothing behind.
	[ -n "$1" ] && [ -n "$folder" ] && rm -rf "$folder"
	exit 0
}

# Pull one base64 field out of the message file. Base64 has no characters that JSON escapes, so
# turning the JSON punctuation into line breaks leaves each key on a line with its value next.
# (A sed pattern over the whole line would slow down badly for data: URLs of several megabytes.)
field() {
	tr '{}:,"' '\n\n\n\n\n' < "$WORK/message" | grep -v '^$' | awk -v key="$1" 'found { print; exit } $0 == key { found = 1 }'
}

# GNU base64 decodes with -d, older macOS only knows -D.
b64decode() {
	base64 -d < "$1" 2>/dev/null || base64 -D < "$1" 2>/dev/null
}

decode_field() {
	field "$1" > "$WORK/$1.b64"
	b64decode "$WORK/$1.b64"
}

WORK="$(mktemp -d "${TMPDIR:-/tmp}/openwithphotoshop-msg.XXXXXX")" || finish io-error

# Read the 4-byte length one byte at a time, so no buffered reader swallows the message after it.
length="$(dd bs=1 count=4 2>/dev/null | od -An -tu4 | tr -d ' \n')"
case "$length" in
	''|*[!0-9]*) finish bad-message ;;
esac
head -c "$length" > "$WORK/message"

# The URL stays in a file: data: URLs can be megabytes, too big for shell string handling.
decode_field url64 > "$WORK/url"
referer="$(decode_field referer64)"
agent="$(decode_field ua64)"
[ -s "$WORK/url" ] || finish bad-message

url_ext=""
stem=image
case "$(head -c 5 "$WORK/url")" in
	data:)
		url=""
		;;
	*)
		url="$(cat "$WORK/url")"
		# Name the file after the last part of the URL path, keeping only harmless characters.
		name="${url%%[?#]*}"
		name="${name##*/}"
		url_ext="$(printf '%s' "${name##*.}" | tr 'A-Z' 'a-z')"
		[ "$url_ext" = "$name" ] && url_ext=""
		stem="$(printf '%s' "${name%.*}" | sed 's/%[0-9A-Fa-f][0-9A-Fa-f]/_/g; s/[^A-Za-z0-9._-]/_/g; s/^[._-]*//' | cut -c1-100)"
		[ -n "$stem" ] || stem=image
		;;
esac

mkdir -p "$DOWNLOAD_ROOT" && folder="$(mktemp -d "$DOWNLOAD_ROOT/XXXXXX")" || finish io-error
file="$folder/$stem.download"

case "$url" in
	'')
		# data:<type>[;base64],<payload>. Only base64 payloads are supported.
		header="$(head -c 300 "$WORK/url" | cut -d, -f1)"
		case "$header" in
			*\;base64) ;;
			*) finish unsupported-url ;;
		esac
		cut -d, -f2- < "$WORK/url" > "$WORK/data.b64"
		b64decode "$WORK/data.b64" > "$file" || finish download-failed
		content_type="${header#data:}"
		content_type="${content_type%%;*}"
		;;
	http://*|https://*|file://*|HTTP://*|HTTPS://*|FILE://*)
		# -q skips ~/.curlrc. The URL is a separate argument after --, so it is never parsed as an option.
		content_type="$(curl -q -fsSL --proto '=http,https,file' --proto-redir '=http,https' --max-redirs 10 \
			--connect-timeout 20 --max-time "$TIMEOUT" --max-filesize "$MAX_BYTES" \
			${referer:+-e "$referer"} ${agent:+-A "$agent"} \
			-o "$file" -w '%{content_type}' -- "$url")" || finish download-failed
		;;
	*)
		finish unsupported-url
		;;
esac
[ -s "$file" ] || finish download-failed

# Pick the extension from the file's contents first, then the server's content type, then the URL.
mime="$(file -b --mime-type "$file" 2>/dev/null)"
for type in "$mime" "${content_type%%;*}"; do
	case "$(printf '%s' "$type" | tr 'A-Z' 'a-z')" in
		image/jpeg|image/pjpeg) ext=jpg ;;
		image/png) ext=png ;;
		image/gif) ext=gif ;;
		image/webp) ext=webp ;;
		image/avif) ext=avif ;;
		image/heic|image/heif) ext=heic ;;
		image/tiff) ext=tif ;;
		image/bmp|image/x-ms-bmp|image/x-bmp) ext=bmp ;;
		image/svg+xml) ext=svg ;;
		image/vnd.adobe.photoshop|image/x-photoshop|application/x-photoshop) ext=psd ;;
		image/x-icon|image/vnd.microsoft.icon) ext=ico ;;
		*) ext="" ;;
	esac
	[ -n "$ext" ] && break
done
if [ -z "$ext" ]; then
	case "$url_ext" in
		''|*[!a-z0-9]*) ext=jpg ;;
		*) ext="$(printf '%s' "$url_ext" | cut -c1-5)" ;;
	esac
fi
mv "$file" "$folder/$stem.$ext" || finish io-error
file="$folder/$stem.$ext"

case "$(uname -s)" in
	Darwin)
		# Photoshop's bundle ID has been the same for every version. If Launch Services does not know it,
		# fall back to the newest "Adobe Photoshop <year>" app in /Applications (skipping the Beta).
		if ! open -b com.adobe.Photoshop "$file" 2>/dev/null; then
			# Sort by the year in the name: plain text order would put "CC 2019" after "2025".
			app="$(ls -d /Applications/Adobe\ Photoshop*/Adobe\ Photoshop*.app 2>/dev/null | grep -v -i beta \
				| sed 's/^\(.*\([0-9][0-9][0-9][0-9]\)\.app\)$/\2 \1/' | sort -n | tail -n 1 | sed 's/^[0-9]* //')"
			[ -n "$app" ] || finish photoshop-not-found
			open -a "$app" "$file" 2>/dev/null || finish open-failed
		fi
		;;
	*)
		# No Photoshop on Linux: open the default image viewer instead, which is handy for testing.
		command -v xdg-open >/dev/null 2>&1 || finish photoshop-not-found
		xdg-open "$file" >/dev/null 2>&1 || finish open-failed
		;;
esac

finish ""
