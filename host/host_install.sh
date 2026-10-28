#!/bin/sh
# Copyright 2014-2026, uncorp.net
# Based on example source by The Chromium Authors
# https://github.com/GoogleChrome/chrome-extensions-samples/tree/main/api-samples/nativeMessaging
# All rights reserved.
# Use of this source code is governed by a BSD-style license that can be found in the LICENSE file.

set -e

DIR="$( cd "$( dirname "$0" )" && pwd )"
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

# Chrome starts the host with a minimal PATH, so pin the absolute path of python3 in the shebang.
PYTHON="$(command -v python3 || true)"
if [ -z "$PYTHON" ]; then
  echo "python3 was not found. Install it first (on macOS: xcode-select --install, or python.org)." >&2
  exit 1
fi
# On macOS /usr/bin/python3 can be a stub that only offers to install the Command Line Tools.
if ! "$PYTHON" -c 'import sys' >/dev/null 2>&1; then
  echo "$PYTHON does not run. Install Python 3 first (on macOS: xcode-select --install, or python.org)." >&2
  exit 1
fi

# Create directory to store native messaging host.
mkdir -p "$TARGET_DIR"

# Copy the host script with the pinned shebang.
HOST_PATH="$TARGET_DIR/$HOST_NAME.py"
{ echo "#!$PYTHON"; tail -n +2 "$DIR/$HOST_NAME.py"; } > "$HOST_PATH"
chmod 755 "$HOST_PATH"

# Copy the manifest with the host path filled in (portable, no sed -i).
sed "s|HOST_PATH|$HOST_PATH|" "$DIR/$HOST_NAME.json" > "$TARGET_DIR/$HOST_NAME.json"
chmod 644 "$TARGET_DIR/$HOST_NAME.json"

echo "$HOST_NAME has been installed in $TARGET_DIR (using $PYTHON)."
