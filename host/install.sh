#!/bin/sh
# Copyright 2014-2026, uncorp.net
# Based on example source by The Chromium Authors
# https://github.com/GoogleChrome/chrome-extensions-samples/tree/main/api-samples/nativeMessaging
# All rights reserved.
# Use of this source code is governed by a BSD-style license that can be found in the LICENSE file.

# WEB INSTALL COMMAND:
# curl -fsSL https://raw.githubusercontent.com/antoniocosta/openwithphotoshop/master/host/install.sh | sh

set -e

BASE_URL=https://raw.githubusercontent.com/antoniocosta/openwithphotoshop/master/host
WORK_DIR="$(mktemp -d)"
trap 'rm -rf "$WORK_DIR"' EXIT

for FILE in host_install.sh net.uncorp.openwithphotoshop.json net.uncorp.openwithphotoshop.py; do
  curl -fsSL -o "$WORK_DIR/$FILE" "$BASE_URL/$FILE"
done

sh "$WORK_DIR/host_install.sh"

echo "ALL DONE!"
