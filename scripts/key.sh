#!/bin/bash
set -euC
umask 077
cd mobile/android
test ! -e key.properties && test ! -e radar.jks || exit 1
export RADAR_PASS=$(openssl rand -hex 32)
keytool -genkeypair -keystore radar.jks -storepass:env RADAR_PASS -keypass:env RADAR_PASS -alias radar -dname 'CN=JobRadar PK' -keyalg RSA -keysize 3072 -validity 10000
printf 'storeFile=radar.jks\nstorePassword=%s\nkeyAlias=radar\nkeyPassword=%s\n' "$RADAR_PASS" "$RADAR_PASS" > key.properties
