@echo off
:: Copyright 2014-2026, uncorp.net
:: All rights reserved.
:: Use of this source code is governed by a BSD-style license that can be found in the LICENSE file.

reg delete "HKCU\Software\Google\Chrome\NativeMessagingHosts\net.uncorp.openwithphotoshop" /f
echo net.uncorp.openwithphotoshop has been uninstalled.
