#!/usr/bin/env python3
# Copyright 2014-2026, uncorp.net
# All rights reserved.
# Use of this source code is governed by a BSD-style license that can be found in the LICENSE file.

# Builds the extension package and talks to the Chrome Web Store API (v2).
# Python 3 standard library plus the openssl command, which signs the service account token.
#
#   python3 scripts/cws.py zip              Build dist/openwithphotoshop-<version>.zip
#   python3 scripts/cws.py status           Show the store status of the item
#   python3 scripts/cws.py upload [ZIP]     Upload a package (builds one if ZIP is omitted)
#   python3 scripts/cws.py publish          Submit the uploaded package for review and publishing
#
# Environment:
#   CWS_SERVICE_ACCOUNT  Service account key, as a path to its JSON file or the JSON itself
#   CWS_PUBLISHER_ID     Publisher ID (Developer Dashboard, Publisher > Settings)
#   CWS_ITEM_ID          Item ID, defaults to the published extension's ID

import base64
import json
import os
import subprocess
import sys
import tempfile
import time
import urllib.error
import urllib.parse
import urllib.request
import zipfile

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
EXTENSION_DIR = os.path.join(ROOT, 'extension')
DIST_DIR = os.path.join(ROOT, 'dist')
DEFAULT_ITEM_ID = 'bfminobcmliekphgidjjdpcieidnemak'
API = 'https://chromewebstore.googleapis.com'
SCOPE = 'https://www.googleapis.com/auth/chromewebstore'
PACKAGE_FILES = ['manifest.json', 'main.js', 'problem.html', 'problem.js', 'icon-xs.png', 'icon-s.png', 'icon-l.png', 'LICENSE']


def fail(message):
	print('Error: ' + message, file=sys.stderr)
	sys.exit(1)


def build_zip():
	with open(os.path.join(EXTENSION_DIR, 'manifest.json'), encoding='utf-8') as f:
		manifest = json.load(f)
	# The store assigns the item's key itself, so the "key" used for unpacked installs stays out of the package.
	manifest.pop('key', None)
	os.makedirs(DIST_DIR, exist_ok=True)
	path = os.path.join(DIST_DIR, 'openwithphotoshop-%s.zip' % manifest['version'])
	with zipfile.ZipFile(path, 'w', zipfile.ZIP_DEFLATED) as z:
		for name in PACKAGE_FILES:
			if name == 'manifest.json':
				z.writestr(name, json.dumps(manifest, indent='\t', ensure_ascii=False) + '\n')
			else:
				z.write(os.path.join(EXTENSION_DIR, name), name)
	return path


def b64url(data):
	return base64.urlsafe_b64encode(data).rstrip(b'=').decode('ascii')


def access_token():
	raw = os.environ.get('CWS_SERVICE_ACCOUNT', '').strip()
	if not raw:
		fail('Set CWS_SERVICE_ACCOUNT to the service account key (a path to the JSON file, or the JSON itself).')
	if not raw.startswith('{'):
		with open(os.path.expanduser(raw), encoding='utf-8') as f:
			raw = f.read()
	account = json.loads(raw)

	now = int(time.time())
	header = b64url(json.dumps({'alg': 'RS256', 'typ': 'JWT'}).encode())
	claims = b64url(json.dumps({
		'iss': account['client_email'], 'scope': SCOPE, 'aud': account['token_uri'],
		'iat': now, 'exp': now + 3600,
	}).encode())
	unsigned = (header + '.' + claims).encode('ascii')

	# Write the private key to a file only this user can read, for as long as openssl needs it.
	fd, key_path = tempfile.mkstemp(suffix='.pem')
	try:
		with os.fdopen(fd, 'w') as f:
			f.write(account['private_key'])
		signature = subprocess.run(['openssl', 'dgst', '-sha256', '-sign', key_path],
			input=unsigned, capture_output=True, check=True).stdout
	finally:
		os.remove(key_path)

	body = urllib.parse.urlencode({
		'grant_type': 'urn:ietf:params:oauth:grant-type:jwt-bearer',
		'assertion': unsigned.decode('ascii') + '.' + b64url(signature),
	}).encode()
	return request('POST', account['token_uri'], body, {'Content-Type': 'application/x-www-form-urlencoded'})['access_token']


def request(method, url, body=None, headers=None):
	req = urllib.request.Request(url, data=body, method=method, headers=headers or {})
	try:
		with urllib.request.urlopen(req, timeout=120) as response:
			text = response.read().decode('utf-8')
	except urllib.error.HTTPError as e:
		fail('%s %s returned %d:\n%s' % (method, url.split('?')[0], e.code, e.read().decode('utf-8', 'replace')))
	return json.loads(text) if text else {}


def item_path():
	publisher = os.environ.get('CWS_PUBLISHER_ID', '').strip()
	if not publisher:
		fail('Set CWS_PUBLISHER_ID (Developer Dashboard, Publisher > Settings).')
	return 'publishers/%s/items/%s' % (publisher, os.environ.get('CWS_ITEM_ID', DEFAULT_ITEM_ID))


def api(method, path, token, body=None, headers=None):
	return request(method, API + path, body, dict(headers or {}, Authorization='Bearer ' + token))


def status(token):
	return api('GET', '/v2/%s:fetchStatus' % item_path(), token)


def upload(token, zip_path):
	with open(zip_path, 'rb') as f:
		data = f.read()
	result = api('POST', '/upload/v2/%s:upload' % item_path(), token, data, {'Content-Type': 'application/zip'})
	state = result.get('uploadState')
	# Large packages are processed asynchronously: poll until the store has finished with it.
	for _ in range(30):
		if state not in ('IN_PROGRESS', 'UPLOAD_IN_PROGRESS'):
			break
		time.sleep(5)
		state = status(token).get('lastAsyncUploadState')
	if state != 'SUCCEEDED':
		fail('Upload did not succeed: %s' % json.dumps(result, indent=2))
	return result


def publish(token):
	return api('POST', '/v2/%s:publish' % item_path(), token, b'{}', {'Content-Type': 'application/json'})


def main():
	command = sys.argv[1] if len(sys.argv) > 1 else ''
	if command == 'zip':
		print(build_zip())
	elif command == 'status':
		print(json.dumps(status(access_token()), indent=2))
	elif command == 'upload':
		zip_path = sys.argv[2] if len(sys.argv) > 2 else build_zip()
		print(json.dumps(upload(access_token(), zip_path), indent=2))
	elif command == 'publish':
		print(json.dumps(publish(access_token()), indent=2))
	else:
		fail('Usage: cws.py zip | status | upload [ZIP] | publish')


if __name__ == '__main__':
	main()
