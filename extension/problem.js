// Copyright 2014-2026, uncorp.net
// All rights reserved.
// Use of this source code is governed by a BSD-style license that can be found in the LICENSE file.

// Explains a failure reported by main.js. The code comes from the extension or the host.
const PROBLEMS = {
	'host': ['Open with Photoshop needs its helper app',
		'The extension uses a small helper app to hand images to Photoshop. It is missing, or it is the old version, which no longer works. Install it (or install it again) with the one-line command on the help page, then try again.'],
	'photoshop-not-found': ['Photoshop was not found',
		'The helper app could not find Adobe Photoshop on this computer. Install Photoshop, or open it once, then try again.'],
	'download-failed': ['The image could not be downloaded',
		'The site may only show this image to signed-in visitors, or the image may no longer exist. Try saving the image from Chrome and opening it in Photoshop instead.'],
	'unsupported-url': ['This kind of image can\'t be opened',
		'The image is not a regular web address (for example, it was created by the page itself). Try saving the image from Chrome and opening it in Photoshop instead.'],
	'too-large': ['The image is too large',
		'Images larger than 500 MB are not opened. Try saving the image from Chrome instead.'],
	'open-failed': ['Photoshop could not be started',
		'The image was downloaded, but Photoshop did not start. Try opening Photoshop first, then try again.'],
};

const code = new URLSearchParams(location.search).get('code') || 'internal-error';
const problem = PROBLEMS[code] || ['Something went wrong',
	'The helper app ran into a problem. Installing it again with the command on the help page often fixes this.'];

document.getElementById('title').textContent = problem[0];
document.getElementById('text').textContent = problem[1];
document.getElementById('code').textContent = 'Error code: ' + code;
