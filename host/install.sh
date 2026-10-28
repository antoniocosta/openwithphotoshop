#!/bin/sh
# Copyright 2014-2026, uncorp.net
# All rights reserved.
# Use of this source code is governed by a BSD-style license that can be found in the LICENSE file.

# Installs the Open with Photoshop native messaging host for the current user (macOS or Linux).
#
#   curl -fsSL https://raw.githubusercontent.com/antoniocosta/openwithphotoshop/master/host/install.sh | sh
#
# Or from a copy of the repository: sh host/install.sh

set -e

HOST_NAME=net.uncorp.openwithphotoshop
EXTENSION_ID=bfminobcmliekphgidjjdpcieidnemak
SOURCE_URL=https://raw.githubusercontent.com/antoniocosta/openwithphotoshop/master/host/openwithphotoshop.sh

if [ "$(uname -s)" = "Darwin" ]; then
  CONFIG="$HOME/Library/Application Support"
  HOST_DIR="$CONFIG/OpenWithPhotoshop"
  CHROME_DIR="$CONFIG/Google/Chrome"
  # Other Chromium browsers that can install the extension from the Chrome Web Store.
  OTHER_DIRS="$CONFIG/Chromium
$CONFIG/Microsoft Edge
$CONFIG/BraveSoftware/Brave-Browser
$CONFIG/Vivaldi"
else
  CONFIG="${XDG_CONFIG_HOME:-$HOME/.config}"
  HOST_DIR="${XDG_DATA_HOME:-$HOME/.local/share}/openwithphotoshop"
  CHROME_DIR="$CONFIG/google-chrome"
  OTHER_DIRS="$CONFIG/chromium
$CONFIG/microsoft-edge
$CONFIG/BraveSoftware/Brave-Browser
$CONFIG/vivaldi"
fi
HOST_PATH="$HOST_DIR/openwithphotoshop.sh"

# Install the host script: from this folder when run from the repository, otherwise from GitHub.
mkdir -p "$HOST_DIR"
LOCAL_SOURCE="$(dirname "$0")/openwithphotoshop.sh"
# When piped into sh, $0 is just "sh", so only trust a local copy when this file itself was run.
if [ "$(basename "$0")" = "install.sh" ] && [ -f "$0" ] && [ -f "$LOCAL_SOURCE" ]; then
  cp "$LOCAL_SOURCE" "$HOST_PATH.tmp"
else
  curl -q -fsSL -o "$HOST_PATH.tmp" "$SOURCE_URL"
fi
chmod 755 "$HOST_PATH.tmp"
mv "$HOST_PATH.tmp" "$HOST_PATH"

write_manifest() {
  mkdir -p "$1/NativeMessagingHosts"
  # Version 0.2 and earlier installed a Python 2 host next to the manifest, which no longer runs.
  rm -f "$1/NativeMessagingHosts/$HOST_NAME.py"
  cat > "$1/NativeMessagingHosts/$HOST_NAME.json" <<EOF
{
  "name": "$HOST_NAME",
  "description": "Open with Photoshop",
  "path": "$HOST_PATH",
  "type": "stdio",
  "allowed_origins": ["chrome-extension://$EXTENSION_ID/"]
}
EOF
  chmod 644 "$1/NativeMessagingHosts/$HOST_NAME.json"
  echo "Registered for $1"
}

# Always register for Chrome, and for any other browser that is installed.
write_manifest "$CHROME_DIR"
echo "$OTHER_DIRS" | while IFS= read -r dir; do
  if [ -d "$dir" ]; then
    write_manifest "$dir"
  fi
done

echo "Open with Photoshop is installed. Right-click an image in Chrome and choose Open with Photoshop."
