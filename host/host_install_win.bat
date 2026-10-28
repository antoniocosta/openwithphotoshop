@echo off
:: Copyright 2014-2026, uncorp.net
:: All rights reserved.
:: Use of this source code is governed by a BSD-style license that can be found in the LICENSE file.

:: Registers the host for the current user. Keep this folder in place: Chrome runs the host from here.
reg add "HKCU\Software\Google\Chrome\NativeMessagingHosts\net.uncorp.openwithphotoshop" /ve /t REG_SZ /d "%~dp0net.uncorp.openwithphotoshop-win.json" /f
echo net.uncorp.openwithphotoshop has been installed.
