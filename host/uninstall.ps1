# Copyright 2014-2026, uncorp.net
# All rights reserved.
# Use of this source code is governed by a BSD-style license that can be found in the LICENSE file.

# Removes the Open with Photoshop native messaging host for the current Windows user. Paste into PowerShell:
#
#   [Net.ServicePointManager]::SecurityProtocol = 'Tls12'; irm https://raw.githubusercontent.com/antoniocosta/openwithphotoshop/master/host/uninstall.ps1 | iex

& {
	$hostName = 'net.uncorp.openwithphotoshop'
	foreach ($browser in @('Google\Chrome', 'Microsoft\Edge', 'Chromium', 'BraveSoftware\Brave-Browser', 'Vivaldi')) {
		Remove-Item -Path "HKCU:\Software\$browser\NativeMessagingHosts\$hostName" -Force -ErrorAction SilentlyContinue
	}
	Remove-Item -LiteralPath (Join-Path $env:LOCALAPPDATA 'OpenWithPhotoshop') -Recurse -Force -ErrorAction SilentlyContinue
	Write-Host "Open with Photoshop's host is uninstalled. Remove the extension itself in chrome://extensions."
}
