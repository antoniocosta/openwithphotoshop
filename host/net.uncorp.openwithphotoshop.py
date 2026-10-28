#!/usr/bin/env python3
# Copyright 2014-2026, uncorp.net
# Based on example source by The Chromium Authors
# https://source.chromium.org/chromium/chromium/src/+/main:chrome/common/extensions/docs/examples/api/nativeMessaging/
# All rights reserved.
# Use of this source code is governed by a BSD-style license that can be found in the LICENSE file.

# Native messaging host: receives {"srcUrl": ...} from the extension, downloads the
# image to a temporary folder and opens it in Photoshop. Python 3 standard library only.

import json
import os
import re
import struct
import subprocess
import sys
import tempfile
import urllib.parse
import urllib.request

ALLOWED_SCHEMES = ('http', 'https', 'data', 'file')
MAX_BYTES = 500 * 1024 * 1024 # Refuse anything bigger than 500 MB
TIMEOUT = 60 # Seconds
DOWNLOAD_DIR = os.path.join(tempfile.gettempdir(), 'openwithphotoshop') # Where images are saved
USER_AGENT = 'Mozilla/5.0 (OpenWithPhotoshop)' # Some servers refuse urllib's default user agent

# Leading bytes of common image formats, used to pick the right file extension.
MAGIC = [
	(b'\xff\xd8\xff', 'jpg'),
	(b'\x89PNG\r\n\x1a\n', 'png'),
	(b'GIF87a', 'gif'),
	(b'GIF89a', 'gif'),
	(b'BM', 'bmp'),
	(b'II*\x00', 'tif'),
	(b'MM\x00*', 'tif'),
	(b'8BPS', 'psd'),
	(b'<svg', 'svg'),
	(b'<?xml', 'svg'),
]
CONTENT_TYPES = {
	'image/jpeg': 'jpg', 'image/png': 'png', 'image/gif': 'gif', 'image/webp': 'webp',
	'image/avif': 'avif', 'image/bmp': 'bmp', 'image/tiff': 'tif', 'image/svg+xml': 'svg',
	'image/vnd.adobe.photoshop': 'psd', 'image/x-icon': 'ico', 'image/vnd.microsoft.icon': 'ico',
	'image/heic': 'heic',
}


def read_message():
	raw_length = sys.stdin.buffer.read(4) # Message length (first 4 bytes, native byte order)
	if len(raw_length) < 4:
		return None
	length = struct.unpack('@I', raw_length)[0]
	return json.loads(sys.stdin.buffer.read(length).decode('utf-8'))


def send_message(message):
	data = json.dumps(message).encode('utf-8')
	sys.stdout.buffer.write(struct.pack('@I', len(data)))
	sys.stdout.buffer.write(data)
	sys.stdout.buffer.flush()


def sniff_extension(head, content_type):
	for magic, ext in MAGIC:
		if head.startswith(magic):
			return ext
	if head[:4] == b'RIFF' and head[8:12] == b'WEBP':
		return 'webp'
	if head[4:8] == b'ftyp':
		brand = head[8:12]
		if brand in (b'avif', b'avis'):
			return 'avif'
		if brand in (b'heic', b'heix', b'mif1'):
			return 'heic'
	return CONTENT_TYPES.get(content_type.split(';')[0].strip().lower())


def safe_stem(url):
	# The name comes from a web page, so keep only harmless characters.
	path = urllib.parse.urlparse(url).path
	stem = os.path.splitext(os.path.basename(urllib.parse.unquote(path)))[0]
	stem = re.sub(r'[^A-Za-z0-9._-]+', '_', stem).strip('._-')[:100]
	return stem or 'image'


def download(url):
	scheme = urllib.parse.urlparse(url).scheme.lower()
	if scheme not in ALLOWED_SCHEMES:
		raise ValueError('Unsupported URL scheme: ' + scheme)

	request = urllib.request.Request(url, headers={'User-Agent': USER_AGENT})
	with urllib.request.urlopen(request, timeout=TIMEOUT) as response:
		data = response.read(MAX_BYTES + 1)
		content_type = response.headers.get('Content-Type', '')
	if len(data) > MAX_BYTES:
		raise ValueError('Image is larger than %d MB' % (MAX_BYTES // (1024 * 1024)))

	ext = sniff_extension(data[:32], content_type) or 'jpg'
	stem = 'image' if scheme == 'data' else safe_stem(url)

	# A fresh folder per image keeps the original name visible in Photoshop without clashes.
	os.makedirs(DOWNLOAD_DIR, exist_ok=True)
	folder = tempfile.mkdtemp(dir=DOWNLOAD_DIR)
	filename = os.path.join(folder, stem + '.' + ext)
	with open(filename, 'wb') as f:
		f.write(data)
	return filename


def open_in_photoshop(filename):
	if sys.platform == 'darwin':
		subprocess.run(['open', '-b', 'com.adobe.Photoshop', filename], check=True)
	elif sys.platform == 'win32':
		# Photoshop.exe is registered under App Paths, so the shell can find it by name.
		os.startfile('Photoshop.exe', arguments='"%s"' % filename)
	else:
		# No Photoshop on Linux: fall back to the default image application.
		subprocess.run(['xdg-open', filename], check=True)


def main():
	message = read_message()
	if message is None:
		return
	try:
		filename = download(message['srcUrl'])
		open_in_photoshop(filename)
		send_message({'ok': True, 'file': filename})
	except Exception as e:
		send_message({'ok': False, 'error': '%s: %s' % (type(e).__name__, e)})


if __name__ == '__main__':
	main()
