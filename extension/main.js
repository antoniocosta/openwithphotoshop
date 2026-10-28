// Copyright 2014-2026, uncorp.net
// Based on example source by The Chromium Authors
// https://github.com/GoogleChrome/chrome-extensions-samples/tree/main/api-samples/nativeMessaging
// All rights reserved.
// Use of this source code is governed by a BSD-style license that can be found in the LICENSE file.

const HOST_NAME = 'net.uncorp.openwithphotoshop';
const MENU_ID = 'open-with-photoshop';

// Menus persist across service worker restarts, so they are only created on install/update.
chrome.runtime.onInstalled.addListener(() => {
	chrome.contextMenus.create({ id: MENU_ID, title: 'Open with Photoshop', contexts: ['image'] });
});

// Base64 of the UTF-8 text, so the host scripts never have to deal with JSON escapes.
// Built in chunks: data: URLs can be megabytes long.
function toBase64(text) {
	const bytes = new TextEncoder().encode(text || '');
	let binary = '';
	for (let i = 0; i < bytes.length; i += 0x8000) {
		binary += String.fromCharCode.apply(null, bytes.subarray(i, i + 0x8000));
	}
	return btoa(binary);
}

function showProblem(code) {
	chrome.tabs.create({ url: chrome.runtime.getURL('problem.html') + '?code=' + encodeURIComponent(code) });
}

chrome.contextMenus.onClicked.addListener((info) => {
	if (info.menuItemId !== MENU_ID) {
		return;
	}

	const message = {
		url64: toBase64(info.srcUrl),
		// Some sites only serve images to requests that look like they come from the page.
		referer64: toBase64(info.pageUrl),
		ua64: toBase64(navigator.userAgent),
	};
	chrome.runtime.sendNativeMessage(HOST_NAME, message, (response) => {
		const error = chrome.runtime.lastError;
		if (error) {
			// Any error here means the host is missing, outdated (such as the Python host from version 0.2) or broken.
			console.error('Open with Photoshop: ' + error.message);
			showProblem('host');
		} else if (!response || !response.ok) {
			console.error('Open with Photoshop host: ' + (response && response.error));
			showProblem((response && response.error) || 'internal-error');
		}
	});
});
