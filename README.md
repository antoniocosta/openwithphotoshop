# Open with Photoshop (for Chrome)

### Open images with Adobe Photoshop directly from Chrome, with a quick right mouse button click.

Handy for designers and inspired by the [Firefox add-on](https://addons.mozilla.org/en-US/firefox/addon/open-with-photoshop/) with the same name.

It has two parts, and you need both:

1. **The Chrome extension**, which adds "Open with Photoshop" to the right-click menu of images. Get it from the [Chrome Web Store](https://chromewebstore.google.com/detail/bfminobcmliekphgidjjdpcieidnemak).
2. **A small native messaging host**, a Python 3 script that downloads the image and hands it to Photoshop. Extensions can't start other apps on their own, so Chrome passes the image address to this script through its [native messaging API](https://developer.chrome.com/docs/extensions/develop/concepts/native-messaging).

Made for **macOS**. Windows support is untested.

If you like this or find it useful, support the project by buying me a coffee.

<a href="https://www.buymeacoffee.com/antoniocosta" target="_blank"><img src="https://cdn.buymeacoffee.com/buttons/v2/default-yellow.png" alt="Buy Me A Coffee" style="height: 40px !important;width: 140px !important;" ></a>

## Install the host

You need Python 3. On macOS, `python3` comes with the Command Line Tools (`xcode-select --install`), or get it from [python.org](https://www.python.org/downloads/) or Homebrew.

To install the host:

	curl -fsSL https://raw.githubusercontent.com/antoniocosta/openwithphotoshop/master/host/install.sh | sh

To uninstall the host:

	curl -fsSL https://raw.githubusercontent.com/antoniocosta/openwithphotoshop/master/host/uninstall.sh | sh

The installer records the full path of your `python3`, because Chrome starts the host with a minimal `PATH`. If you later move or reinstall Python, run the installer again.

Downloaded images are saved in an `openwithphotoshop` folder inside your temporary folder (`$TMPDIR` on macOS), which the system clears from time to time. Use "Save As" in Photoshop to keep an image.

## Windows (untested)

- Install [Python 3.10 or later](https://www.python.org/downloads/).
- Download this repository (Code, then Download ZIP) and move its `host` folder somewhere permanent.
- Double-click `host_install_win.bat` in that folder. It adds the registry key

  `HKEY_CURRENT_USER\Software\Google\Chrome\NativeMessagingHosts\net.uncorp.openwithphotoshop`

  pointing to `net.uncorp.openwithphotoshop-win.json` in the same folder.

To uninstall, run `host_uninstall_win.bat` and delete the folder.

## Troubleshooting

If the host is missing, clicking the menu item opens this page. Other errors are logged to the extension's service worker console: Open `chrome://extensions`, turn on Developer mode and click "service worker" under Open with Photoshop.

## Development

To try the extension from source, open `chrome://extensions`, turn on Developer mode and use "Load unpacked" on the `extension` folder. An unpacked extension gets a different ID, so install the host with `sh host/host_install.sh` and add `chrome-extension://<that ID>/` to `allowed_origins` in the installed host manifest (`~/Library/Application Support/Google/Chrome/NativeMessagingHosts/net.uncorp.openwithphotoshop.json` on macOS). Running the installer again resets that list.

On Linux there is no Photoshop, so the host opens images in the default image viewer instead, which is handy for testing.

## See also

[photoshopscripts](https://github.com/antoniocosta/photoshopscripts): More Photoshop tools of mine, such as exporting layer comps to files.

---

[Full source on GitHub](https://github.com/antoniocosta/openwithphotoshop). Largely based on [sample source](https://github.com/GoogleChrome/chrome-extensions-samples/tree/main/api-samples/nativeMessaging) by The Chromium Authors. Photoshop copyrighted and trademarked by Adobe.
