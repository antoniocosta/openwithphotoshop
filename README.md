# Open with Photoshop (for Chrome)

### Open images with Adobe Photoshop directly from Chrome, with a quick right mouse button click.

Handy for designers and inspired by the [Firefox plugin](https://addons.mozilla.org/en-US/firefox/addon/open-with-photoshop/) with the same name.

The [extension](https://chromewebstore.google.com/detail/bfminobcmliekphgidjjdpcieidnemak) uses [Chrome's native messaging API](https://developer.chrome.com/docs/extensions/develop/concepts/native-messaging), so besides the extension you must ALSO install a small native messaging host (a Python 3 script that downloads the image and hands it to Photoshop). Tested on **macOS**.

If you like this or find it useful, support the project by buying me a coffee.

<a href="https://www.buymeacoffee.com/antoniocosta" target="_blank"><img src="https://cdn.buymeacoffee.com/buttons/v2/default-yellow.png" alt="Buy Me A Coffee" style="height: 40px !important;width: 140px !important;" ></a>

## Install the host

You need Python 3. On macOS, `python3` comes with the Command Line Tools (`xcode-select --install`), or get it from [python.org](https://www.python.org/downloads/) or Homebrew.

To install the host:

	curl -fsSL https://raw.githubusercontent.com/antoniocosta/openwithphotoshop/master/host/install.sh | sh

To uninstall the host:

	curl -fsSL https://raw.githubusercontent.com/antoniocosta/openwithphotoshop/master/host/uninstall.sh | sh

The installer records the full path of your `python3`, because Chrome starts the host with a minimal `PATH`. If you later move or reinstall Python, run the installer again.

Downloaded images are kept in a `openwithphotoshop` folder inside your temporary folder (`$TMPDIR` on macOS), which the system cleans up over time.

## Windows (untested)

- Install [Python 3.10 or later](https://www.python.org/downloads/).
- Download the `host` folder of this repository and keep it somewhere permanent.
- Double-click `host_install_win.bat` in that folder. It adds the registry key

  `HKEY_CURRENT_USER\Software\Google\Chrome\NativeMessagingHosts\net.uncorp.openwithphotoshop`

  pointing to `net.uncorp.openwithphotoshop-win.json` in the same folder.

To uninstall, run `host_uninstall_win.bat` and delete the folder.

## Troubleshooting

If the host is missing, clicking the menu item opens this page. Other errors are logged to the extension's service worker console: open `chrome://extensions`, turn on Developer mode and click "service worker" under Open with Photoshop.

## Development

To try the extension from source, open `chrome://extensions`, turn on Developer mode and use "Load unpacked" on the `extension` folder. An unpacked extension gets a different ID, so add `chrome-extension://<that ID>/` to `allowed_origins` in the installed host manifest (`~/Library/Application Support/Google/Chrome/NativeMessagingHosts/net.uncorp.openwithphotoshop.json` on macOS).

[Full source on GitHub](https://github.com/antoniocosta/openwithphotoshop).

---

Largely based on [sample source](https://source.chromium.org/chromium/chromium/src/+/main:chrome/common/extensions/docs/examples/api/nativeMessaging/) by The Chromium Authors. Photoshop copyrighted and trademarked by Adobe.
