#!/bin/sh
# Copyright 2014-2026, uncorp.net
# Based on example source by The Chromium Authors
# https://source.chromium.org/chromium/chromium/src/+/main:chrome/common/extensions/docs/examples/api/nativeMessaging/
# All rights reserved.
# Use of this source code is governed by a BSD-style license that can be found in the LICENSE file.

# WEB UNINSTALL COMMAND:
# curl -fsSL https://raw.githubusercontent.com/antoniocosta/openwithphotoshop/master/host/uninstall.sh | sh

set -e

BASE_URL=https://raw.githubusercontent.com/antoniocosta/openwithphotoshop/master/host
WORK_DIR="$(mktemp -d)"
trap 'rm -rf "$WORK_DIR"' EXIT

curl -fsSL -o "$WORK_DIR/host_uninstall.sh" "$BASE_URL/host_uninstall.sh"

sh "$WORK_DIR/host_uninstall.sh"

echo "ALL DONE!"
