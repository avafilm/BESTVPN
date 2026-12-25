# BESTVPN — Android client source

This is an Android Flutter project scaffold for BESTVPN. It includes a dark RTL interface, local server list, multi-line URI import, protocol labeling, country-flag heuristics from server names, and a sing-box connection adapter.

## Important
- This is source code, not a prebuilt APK. It has not been compiled or device-tested in this environment.
- The app uses the community Flutter `sing_box` package as the sing-box/libbox bridge. API/package changes may require small integration adjustments against the current package version.
- Flags are inferred from the server display name; a proxy URI does not reliably encode its physical country. Accurate flags require IP geolocation after connection.
- Protocol availability depends on the bundled sing-box core build and server configuration. No VPN service can connect without valid working server credentials.

## Build
1. Install Flutter (stable), Android Studio, Android SDK and Android NDK.
2. Open this folder in Android Studio or run `flutter pub get`.
3. Review the current `sing_box` package's Android setup and permissions for your selected version.
4. Run `flutter run` on an Android device. Android will ask for VPN permission on first connection.
5. Build with `flutter build apk --release` after resolving any package-version API changes.

## Notes
The app does not include proxy servers, subscriptions, credentials, or a VPN service of its own. Add your own valid VLESS/VMess/Trojan/Shadowsocks/etc. links.
