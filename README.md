# Open with Photoshop (for Chrome)

### Open images with Adobe Photoshop directly from Chrome, with a quick right mouse button click.

Handy for designers and inspired by the [Firefox add-on](https://addons.mozilla.org/en-US/firefox/addon/open-with-photoshop/) with the same name. Works on **macOS** and **Windows**, in Chrome and in other Chromium browsers (Edge, Brave, Vivaldi) that install extensions from the Chrome Web Store.

> **Untested:** Version 0.3 was rewritten in 2026 to keep working for the people who still use it. It was written carefully and its logic was tested on Linux, but nobody has tried it on a real Mac or Windows PC with Photoshop yet. If something doesn't work, please [open an issue](https://github.com/antoniocosta/openwithphotoshop/issues).

If you like this or find it useful, support the project by buying me a coffee.

<a href="https://www.buymeacoffee.com/antoniocosta" target="_blank"><img src="https://cdn.buymeacoffee.com/buttons/v2/default-yellow.png" alt="Buy Me A Coffee" style="height: 40px !important;width: 140px !important;" ></a>

## Install

It has two parts, and you need both:

1. **The extension.** Add it from the [Chrome Web Store](https://chromewebstore.google.com/detail/bfminobcmliekphgidjjdpcieidnemak). It adds "Open with Photoshop" to the right-click menu of images.
2. **A small helper**, which downloads the image and hands it to Photoshop. Extensions can't start other apps on their own, so Chrome passes the image address to the helper through its [native messaging API](https://developer.chrome.com/docs/extensions/develop/concepts/native-messaging). It uses only what comes with your computer, so there is nothing else to install first.

**On macOS**, paste this into Terminal:

	curl -fsSL https://raw.githubusercontent.com/antoniocosta/openwithphotoshop/master/host/install.sh | sh

**On Windows**, paste this into PowerShell (no administrator rights needed):

	[Net.ServicePointManager]::SecurityProtocol = 'Tls12'; irm https://raw.githubusercontent.com/antoniocosta/openwithphotoshop/master/host/install.ps1 | iex

Then right-click any image in Chrome and choose **Open with Photoshop**.

### Did it stop working?

Version 0.2 and earlier used a Python 2 helper, which current Macs and Windows PCs can't run any more. Run the install command above once: It replaces the old helper. When the helper is missing or outdated, clicking the menu item opens a page that says so.

## Uninstall

Remove the extension in `chrome://extensions`, then remove the helper.

**macOS:**

	curl -fsSL https://raw.githubusercontent.com/antoniocosta/openwithphotoshop/master/host/uninstall.sh | sh

**Windows (PowerShell):**

	[Net.ServicePointManager]::SecurityProtocol = 'Tls12'; irm https://raw.githubusercontent.com/antoniocosta/openwithphotoshop/master/host/uninstall.ps1 | iex

## How it works

- The extension sends the image address (plus the page address and Chrome's user agent, because some sites only serve images to requests that look like they come from their pages) to the helper.
- **macOS:** The helper is a shell script (`host/openwithphotoshop.sh`) that uses `curl` and opens the image with `open -b com.adobe.Photoshop`. It is installed in `~/Library/Application Support/OpenWithPhotoshop`.
- **Windows:** The helper is a Windows PowerShell 5.1 script (`host/openwithphotoshop.ps1`) started by a small batch file. It finds the newest installed Photoshop and starts it. Everything is installed in `%LOCALAPPDATA%\OpenWithPhotoshop`, and registered for the current user only.
- Images are saved in an `OpenWithPhotoshop` folder in your temporary folder, which the system clears from time to time. Use "Save As" in Photoshop to keep an image.

What it can't do: Open images that are only visible when signed in to a site (the helper doesn't have your Chrome cookies), and images that a page builds itself (`blob:` addresses). Save those from Chrome instead.

## Troubleshooting

- **A page says the helper is missing:** Run the install command again.
- **"Photoshop was not found":** On Windows, the helper looks in `Program Files\Adobe` and in the Windows registry. On macOS, it asks the system for Photoshop, then looks in `/Applications`.
- **Windows at work:** Company policies that block PowerShell scripts will also block the helper.
- **More detail:** Open `chrome://extensions`, turn on Developer mode and click "service worker" under Open with Photoshop to see the error messages.

## Development

- `extension/`: The Chrome extension (Manifest V3).
- `host/`: The helper for macOS and Linux (`.sh`) and Windows (`.ps1`), with their install and uninstall scripts. On Linux there is no Photoshop, so the helper opens images in the default image viewer, which is handy for testing.
- `scripts/cws.py`: Builds the Web Store package and uploads it through the Chrome Web Store API. Run it from a server, never from GitHub Actions (the owner, 2026-11-27: No GitHub builds). It needs the service account JSON key and the publisher ID, kept outside the repo.

To try the extension from source, open `chrome://extensions`, turn on Developer mode, click **Load unpacked** and choose the `extension` folder. Then install the helper from your copy with `sh host/install.sh` (macOS) or `powershell -ExecutionPolicy Bypass -File host\install.ps1` (Windows). The `key` in the extension's manifest gives the unpacked extension the same ID as the Web Store version (`bfminobcmliekphgidjjdpcieidnemak`), so the helper accepts it. `scripts/cws.py` leaves the key out of the Web Store package.

## See also

[photoshopscripts](https://github.com/antoniocosta/photoshopscripts): More Photoshop tools of mine, such as exporting layer comps to files.

---

[Full source on GitHub](https://github.com/antoniocosta/openwithphotoshop). [Privacy policy](PRIVACY.md). Originally based on [sample source](https://github.com/GoogleChrome/chrome-extensions-samples/tree/main/api-samples/nativeMessaging) by The Chromium Authors. Photoshop copyrighted and trademarked by Adobe.
