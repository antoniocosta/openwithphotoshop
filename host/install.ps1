# Copyright 2014-2026, uncorp.net
# All rights reserved.
# Use of this source code is governed by a BSD-style license that can be found in the LICENSE file.

# Installs the Open with Photoshop native messaging host for the current Windows user. Paste into PowerShell:
#
#   [Net.ServicePointManager]::SecurityProtocol = 'Tls12'; irm https://raw.githubusercontent.com/antoniocosta/openwithphotoshop/master/host/install.ps1 | iex
#
# Or from a copy of the repository: powershell -ExecutionPolicy Bypass -File host\install.ps1
# No administrator rights needed: everything goes in %LOCALAPPDATA% and HKEY_CURRENT_USER.

$OpenWithPhotoshopSource = $PSScriptRoot

# Run in a script block so settings and failures stay out of the user's PowerShell session
# (this script is usually run with iex, where "exit" would close their window).
& {
	$ErrorActionPreference = 'Stop'
	$hostName = 'net.uncorp.openwithphotoshop'
	$extensionId = 'bfminobcmliekphgidjjdpcieidnemak'
	$sourceUrl = 'https://raw.githubusercontent.com/antoniocosta/openwithphotoshop/master/host/openwithphotoshop.ps1'
	$hostDir = Join-Path $env:LOCALAPPDATA 'OpenWithPhotoshop'
	$utf8 = New-Object System.Text.UTF8Encoding $false # Without a byte order mark, which JSON readers may refuse

	try {
		$null = New-Item -ItemType Directory -Path $hostDir -Force

		# The host script: from this folder when run from the repository, otherwise from GitHub.
		$hostScript = Join-Path $hostDir 'openwithphotoshop.ps1'
		$localSource = ''
		if ($OpenWithPhotoshopSource) { $localSource = Join-Path $OpenWithPhotoshopSource 'openwithphotoshop.ps1' }
		if ($localSource -and (Test-Path -LiteralPath $localSource)) {
			Copy-Item -LiteralPath $localSource -Destination $hostScript -Force
		} else {
			try {
				[System.Net.ServicePointManager]::SecurityProtocol = [System.Net.ServicePointManager]::SecurityProtocol -bor [System.Net.SecurityProtocolType]::Tls12
			} catch {}
			(New-Object System.Net.WebClient).DownloadFile($sourceUrl, $hostScript)
		}

		# Chrome runs hosts that are not .exe files through cmd.exe, so a batch file starts PowerShell.
		# "@echo off" matters: anything cmd.exe prints would corrupt the messages to Chrome.
		$batch = "@echo off`r`n" +
			"`"%SystemRoot%\System32\WindowsPowerShell\v1.0\powershell.exe`" -NoProfile -NonInteractive -ExecutionPolicy Bypass -File `"%~dp0openwithphotoshop.ps1`"`r`n"
		[System.IO.File]::WriteAllText((Join-Path $hostDir 'openwithphotoshop.bat'), $batch, [System.Text.Encoding]::ASCII)

		# On Windows the path may be relative to the manifest, which avoids escaping the user's folder name.
		$manifest = "{`r`n" +
			"  `"name`": `"$hostName`",`r`n" +
			"  `"description`": `"Open with Photoshop`",`r`n" +
			"  `"path`": `"openwithphotoshop.bat`",`r`n" +
			"  `"type`": `"stdio`",`r`n" +
			"  `"allowed_origins`": [`"chrome-extension://$extensionId/`"]`r`n" +
			"}`r`n"
		$manifestPath = Join-Path $hostDir "$hostName.json"
		[System.IO.File]::WriteAllText($manifestPath, $manifest, $utf8)

		# Always register for Chrome (Edge falls back to Chrome's key too), and for other installed browsers.
		foreach ($browser in @('Google\Chrome', 'Microsoft\Edge', 'Chromium', 'BraveSoftware\Brave-Browser', 'Vivaldi')) {
			if ($browser -eq 'Google\Chrome' -or (Test-Path -LiteralPath "HKCU:\Software\$browser")) {
				$null = New-Item -Path "HKCU:\Software\$browser\NativeMessagingHosts\$hostName" -Value $manifestPath -Force
			}
		}

		Write-Host 'Open with Photoshop is installed. Right-click an image in Chrome and choose Open with Photoshop.'
	} catch {
		Write-Host ('Open with Photoshop could not be installed: ' + $_.Exception.Message) -ForegroundColor Red
	}
}
