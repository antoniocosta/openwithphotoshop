// Copyright 2014-2026, uncorp.net
// Based on example source by The Chromium Authors
// https://source.chromium.org/chromium/chromium/src/+/main:chrome/common/extensions/docs/examples/api/nativeMessaging/
// All rights reserved.
// Use of this source code is governed by a BSD-style license that can be found in the LICENSE file.

const HOST_NAME = 'net.uncorp.openwithphotoshop';
const MENU_ID = 'open-with-photoshop';
const INSTALL_HELP_URL = 'https://github.com/antoniocosta/openwithphotoshop#install-the-host';

// Menus persist across service worker restarts, so they are only created on install/update.
chrome.runtime.onInstalled.addListener(() => {
	chrome.contextMenus.create({ id: MENU_ID, title: 'Open with Photoshop', contexts: ['image'] });
});

chrome.contextMenus.onClicked.addListener((info) => {
	if (info.menuItemId !== MENU_ID) {
		return;
	}

	chrome.runtime.sendNativeMessage(HOST_NAME, { srcUrl: info.srcUrl }, (response) => {
		const error = chrome.runtime.lastError;
		if (error) {
			console.error('Open with Photoshop: ' + error.message);
			// The host is a separate install, so point the user to the instructions when it is missing.
			if (/not found/i.test(error.message)) {
				chrome.tabs.create({ url: INSTALL_HELP_URL });
			}
		} else if (response && !response.ok) {
			console.error('Open with Photoshop host: ' + response.error);
		}
	});
});
