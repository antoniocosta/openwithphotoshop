#!/bin/sh
# Copyright 2014-2026, uncorp.net
# Based on example source by The Chromium Authors
# https://source.chromium.org/chromium/chromium/src/+/main:chrome/common/extensions/docs/examples/api/nativeMessaging/
# All rights reserved.
# Use of this source code is governed by a BSD-style license that can be found in the LICENSE file.

set -e

HOST_NAME=net.uncorp.openwithphotoshop

if [ "$(uname -s)" = "Darwin" ]; then
  if [ "$(id -u)" = "0" ]; then
    TARGET_DIR="/Library/Google/Chrome/NativeMessagingHosts"
  else
    TARGET_DIR="$HOME/Library/Application Support/Google/Chrome/NativeMessagingHosts"
  fi
else
  if [ "$(id -u)" = "0" ]; then
    TARGET_DIR="/etc/opt/chrome/native-messaging-hosts"
  else
    TARGET_DIR="$HOME/.config/google-chrome/NativeMessagingHosts"
  fi
fi

rm -f "$TARGET_DIR/$HOST_NAME.json" "$TARGET_DIR/$HOST_NAME.py"
echo "$HOST_NAME has been uninstalled."
