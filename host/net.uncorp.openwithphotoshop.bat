@echo off
:: Copyright 2014-2026, uncorp.net
:: Based on example source by The Chromium Authors
:: https://source.chromium.org/chromium/chromium/src/+/main:chrome/common/extensions/docs/examples/api/nativeMessaging/
:: All rights reserved.
:: Use of this source code is governed by a BSD-style license that can be found in the LICENSE file.

:: Prefer the py launcher (python.org installs), fall back to python on the PATH.
where py >nul 2>nul
if %errorlevel%==0 (
	py -3 "%~dp0net.uncorp.openwithphotoshop.py" %*
) else (
	python "%~dp0net.uncorp.openwithphotoshop.py" %*
)
