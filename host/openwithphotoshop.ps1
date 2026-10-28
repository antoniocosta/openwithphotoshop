# Copyright 2014-2026, uncorp.net
# All rights reserved.
# Use of this source code is governed by a BSD-style license that can be found in the LICENSE file.

# Native messaging host for Windows. Uses only Windows PowerShell 5.1, which every Windows 10 and 11 PC has.
# Chrome starts it through openwithphotoshop.bat (Chrome runs hosts that are not .exe files with cmd.exe).
#
# Chrome writes one message to stdin: a 32-bit length in native byte order, then UTF-8 JSON:
#   {"url64":"<base64>","referer64":"<base64>","ua64":"<base64>"}
# It downloads the image to a temporary folder, opens it in Photoshop and replies
# {"ok":true} or {"ok":false,"error":"<code>"}.
#
# Nothing may be written to stdout except the reply, so every result is discarded or captured.

$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'

$MaxBytes = 500MB
$DownloadRoot = Join-Path ([System.IO.Path]::GetTempPath()) 'OpenWithPhotoshop'

function Send-Reply([string]$ErrorCode) {
	if ($ErrorCode) {
		$json = '{"ok":false,"error":"' + $ErrorCode + '"}'
	} else {
		$json = '{"ok":true}'
	}
	$bytes = [System.Text.Encoding]::UTF8.GetBytes($json)
	$stdout = [System.Console]::OpenStandardOutput()
	$stdout.Write([System.BitConverter]::GetBytes([int32]$bytes.Length), 0, 4)
	$stdout.Write($bytes, 0, $bytes.Length)
	$stdout.Flush()
}

# A failure with a known code, reported to the extension instead of a generic one.
function Fail([string]$ErrorCode) {
	throw (New-Object System.Exception ('owps:' + $ErrorCode))
}

function Read-Message {
	$reader = New-Object System.IO.BinaryReader ([System.Console]::OpenStandardInput())
	$length = $reader.ReadInt32() # Little-endian, the native byte order on every Windows PC
	return [System.Text.Encoding]::UTF8.GetString($reader.ReadBytes($length))
}

# One base64 field of the message, decoded. A regular expression instead of ConvertFrom-Json, which in
# Windows PowerShell 5.1 has a size limit that a data: URL of a few megabytes can exceed.
function Get-MessageField([string]$Message, [string]$Name) {
	$match = [System.Text.RegularExpressions.Regex]::Match($Message, '"' + $Name + '":"([A-Za-z0-9+/=]*)"')
	if (-not $match.Success -or -not $match.Groups[1].Value) { return '' }
	return [System.Text.Encoding]::UTF8.GetString([System.Convert]::FromBase64String($match.Groups[1].Value))
}

# Pick a file extension from the image's first bytes.
function Get-ImageExtension([byte[]]$Data) {
	function StartsWith([byte[]]$Prefix, [int]$Offset = 0) {
		if ($Data.Length -lt $Offset + $Prefix.Length) { return $false }
		for ($i = 0; $i -lt $Prefix.Length; $i++) {
			if ($Data[$Offset + $i] -ne $Prefix[$i]) { return $false }
		}
		return $true
	}
	$ascii = [System.Text.Encoding]::ASCII
	if (StartsWith ([byte[]](0xFF, 0xD8, 0xFF))) { return 'jpg' }
	if (StartsWith ([byte[]](0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A))) { return 'png' }
	if ((StartsWith $ascii.GetBytes('GIF87a')) -or (StartsWith $ascii.GetBytes('GIF89a'))) { return 'gif' }
	if ((StartsWith $ascii.GetBytes('RIFF')) -and (StartsWith $ascii.GetBytes('WEBP') 8)) { return 'webp' }
	if (StartsWith $ascii.GetBytes('ftyp') 4) {
		if ((StartsWith $ascii.GetBytes('avif') 8) -or (StartsWith $ascii.GetBytes('avis') 8)) { return 'avif' }
		if ((StartsWith $ascii.GetBytes('heic') 8) -or (StartsWith $ascii.GetBytes('heix') 8) -or (StartsWith $ascii.GetBytes('mif1') 8)) { return 'heic' }
	}
	if (StartsWith $ascii.GetBytes('8BPS')) { return 'psd' }
	if ((StartsWith ([byte[]](0x49, 0x49, 0x2A, 0x00))) -or (StartsWith ([byte[]](0x4D, 0x4D, 0x00, 0x2A)))) { return 'tif' }
	if (StartsWith $ascii.GetBytes('BM')) { return 'bmp' }
	if ((StartsWith $ascii.GetBytes('<svg')) -or (StartsWith $ascii.GetBytes('<?xml'))) { return 'svg' }
	return ''
}

function Get-ContentTypeExtension([string]$ContentType) {
	if (-not $ContentType) { return '' }
	switch ($ContentType.Split(';')[0].Trim().ToLowerInvariant()) {
		'image/jpeg' { return 'jpg' }
		'image/png' { return 'png' }
		'image/gif' { return 'gif' }
		'image/webp' { return 'webp' }
		'image/avif' { return 'avif' }
		'image/heic' { return 'heic' }
		'image/tiff' { return 'tif' }
		'image/bmp' { return 'bmp' }
		'image/svg+xml' { return 'svg' }
		'image/vnd.adobe.photoshop' { return 'psd' }
		'image/x-icon' { return 'ico' }
		'image/vnd.microsoft.icon' { return 'ico' }
	}
	return ''
}

function Get-Image([string]$Url, [string]$Referer, [string]$UserAgent) {
	if ($Url -match '^data:([^;,]*)(;[^,]*)?,(.*)$') {
		# Copy the groups first: the next -match replaces $Matches.
		$mediaType = $Matches[1]
		$parameters = $Matches[2]
		$payload = $Matches[3]
		if ($parameters -match ';base64') {
			$data = [System.Convert]::FromBase64String($payload)
		} else {
			$data = [System.Text.Encoding]::UTF8.GetBytes([System.Uri]::UnescapeDataString($payload))
		}
		return @{ Data = $data; ContentType = $mediaType }
	}
	$uri = New-Object System.Uri $Url
	if (@('http', 'https', 'file') -notcontains $uri.Scheme) { Fail 'unsupported-url' }

	# Windows PowerShell 5.1 can default to old TLS versions, which many servers refuse.
	try {
		[System.Net.ServicePointManager]::SecurityProtocol = [System.Net.ServicePointManager]::SecurityProtocol -bor [System.Net.SecurityProtocolType]::Tls12
	} catch {}

	# WebClient instead of Invoke-WebRequest, which can stop to ask for confirmation since the December 2025 update.
	$client = New-Object System.Net.WebClient
	if ($UserAgent) { $client.Headers['User-Agent'] = $UserAgent }
	if ($Referer -and $uri.Scheme -ne 'file') { $client.Headers['Referer'] = $Referer }
	try {
		$data = $client.DownloadData($uri)
	} catch {
		Fail 'download-failed'
	}
	$contentType = ''
	if ($client.ResponseHeaders) { $contentType = $client.ResponseHeaders['Content-Type'] }
	return @{ Data = $data; ContentType = $contentType }
}

# The newest installed Photoshop.exe, from the App Paths registry entry and the usual install folders.
function Find-Photoshop {
	$candidates = @()
	foreach ($root in @('HKLM:', 'HKCU:')) {
		try {
			$path = (Get-ItemProperty -LiteralPath "$root\SOFTWARE\Microsoft\Windows\CurrentVersion\App Paths\Photoshop.exe" -ErrorAction Stop).'(default)'
			if ($path) { $candidates += $path.Trim('"') }
		} catch {}
	}
	foreach ($programFiles in @($env:ProgramW6432, $env:ProgramFiles) | Select-Object -Unique) {
		if ($programFiles) {
			$candidates += @(Get-ChildItem -Path (Join-Path $programFiles 'Adobe\Adobe Photoshop*\Photoshop.exe') -ErrorAction SilentlyContinue | ForEach-Object { $_.FullName })
		}
	}
	$best = $null
	$bestVersion = New-Object System.Version 0, 0
	foreach ($candidate in $candidates | Select-Object -Unique) {
		if (-not (Test-Path -LiteralPath $candidate -PathType Leaf)) { continue }
		# The Beta is installed side by side; only use it when it is the only Photoshop.
		$isBeta = $candidate -match 'beta'
		$version = New-Object System.Version 0, 0
		try {
			$info = (Get-Item -LiteralPath $candidate).VersionInfo
			$version = New-Object System.Version $info.FileMajorPart, $info.FileMinorPart, $info.FileBuildPart
		} catch {}
		if ($isBeta) { $version = New-Object System.Version 0, 1 }
		if ($best -eq $null -or $version -gt $bestVersion) {
			$best = $candidate
			$bestVersion = $version
		}
	}
	return $best
}

try {
	$message = Read-Message
	$url = Get-MessageField $message 'url64'
	$referer = Get-MessageField $message 'referer64'
	$userAgent = Get-MessageField $message 'ua64'
	if (-not $url) { Fail 'bad-message' }

	$photoshop = Find-Photoshop
	if (-not $photoshop) { Fail 'photoshop-not-found' }

	$image = Get-Image $url $referer $userAgent
	if (-not $image.Data -or $image.Data.Length -eq 0) { Fail 'download-failed' }
	if ($image.Data.Length -gt $MaxBytes) { Fail 'too-large' }

	# Name the file after the last part of the URL path, keeping only harmless characters.
	# Plain string handling: System.IO.Path methods throw on characters such as | that URLs can contain.
	$name = ($url -split '[?#]')[0]
	$name = $name.Substring($name.LastIndexOf('/') + 1)
	if ($url.StartsWith('data:')) { $name = 'image' }
	$urlExt = ''
	$dot = $name.LastIndexOf('.')
	if ($dot -gt 0) {
		$urlExt = $name.Substring($dot + 1).ToLowerInvariant()
		$name = $name.Substring(0, $dot)
	}
	$stem = $name -replace '%[0-9A-Fa-f]{2}', '_' -replace '[^A-Za-z0-9._-]', '_'
	$stem = $stem.TrimStart('.', '_', '-')
	if ($stem.Length -gt 100) { $stem = $stem.Substring(0, 100) }
	if (-not $stem) { $stem = 'image' }

	$ext = Get-ImageExtension $image.Data
	if (-not $ext) { $ext = Get-ContentTypeExtension $image.ContentType }
	if (-not $ext) {
		$ext = $urlExt
		if ($ext -notmatch '^[a-z0-9]{1,5}$') { $ext = 'jpg' }
	}

	# A fresh folder per image keeps the original name visible in Photoshop without clashes.
	$folder = Join-Path $DownloadRoot ([System.IO.Path]::GetRandomFileName())
	$null = New-Item -ItemType Directory -Path $folder -Force
	$file = Join-Path $folder ($stem + '.' + $ext)
	[System.IO.File]::WriteAllBytes($file, $image.Data)

	# Start Photoshop through WMI so it is not a child of this host: Chrome ends the host's whole
	# process tree when the host exits, which would close a Photoshop that this host started.
	$commandLine = '"' + $photoshop + '" "' + $file + '"'
	$result = Invoke-CimMethod -ClassName Win32_Process -MethodName Create -Arguments @{ CommandLine = $commandLine }
	if ($result.ReturnValue -ne 0) { Fail 'open-failed' }

	Send-Reply ''
} catch {
	$code = 'internal-error'
	if ($_.Exception.Message -like 'owps:*') { $code = $_.Exception.Message.Substring(5) }
	try { Send-Reply $code } catch {}
}
exit 0
