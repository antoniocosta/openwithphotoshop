#!/bin/sh
# Copyright 2014-2026, uncorp.net
# All rights reserved.
# Use of this source code is governed by a BSD-style license that can be found in the LICENSE file.

# Removes the Open with Photoshop native messaging host for the current user (macOS or Linux).
#
#   curl -fsSL https://raw.githubusercontent.com/antoniocosta/openwithphotoshop/master/host/uninstall.sh | sh

HOST_NAME=net.uncorp.openwithphotoshop

if [ "$(uname -s)" = "Darwin" ]; then
  CONFIG="$HOME/Library/Application Support"
  HOST_DIR="$CONFIG/OpenWithPhotoshop"
  BROWSER_DIRS="$CONFIG/Google/Chrome
$CONFIG/Chromium
$CONFIG/Microsoft Edge
$CONFIG/BraveSoftware/Brave-Browser
$CONFIG/Vivaldi"
else
  CONFIG="${XDG_CONFIG_HOME:-$HOME/.config}"
  HOST_DIR="${XDG_DATA_HOME:-$HOME/.local/share}/openwithphotoshop"
  BROWSER_DIRS="$CONFIG/google-chrome
$CONFIG/chromium
$CONFIG/microsoft-edge
$CONFIG/BraveSoftware/Brave-Browser
$CONFIG/vivaldi"
fi

echo "$BROWSER_DIRS" | while IFS= read -r dir; do
  # The .py file is the host from version 0.2 and earlier.
  rm -f "$dir/NativeMessagingHosts/$HOST_NAME.json" "$dir/NativeMessagingHosts/$HOST_NAME.py"
done
rm -rf "$HOST_DIR"

echo "Open with Photoshop's host is uninstalled. Remove the extension itself in chrome://extensions."
