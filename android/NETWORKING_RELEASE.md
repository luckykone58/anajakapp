# Android release APK — networking checklist

## 1. `INTERNET` permission (required)

`AndroidManifest.xml` must include:

```xml
<uses-permission android:name="android.permission.INTERNET" />
```

Without it, **debug** may still seem to work in some setups, but **release** installs often cannot open sockets.

## 2. API URL

Use a **public HTTPS** base URL (see `lib/core/config/app_config.dart`).  
Do **not** point production builds at `localhost`, `10.0.2.2`, or `http://` unless you also allow cleartext (see below).

## 3. Cleartext HTTP

- Production API: `https://www.anajakhd.com/...` — no cleartext needed.
- Dev-only HTTP: `res/xml/network_security_config.xml` allows cleartext for `anajak.local`, `localhost`, `10.0.2.2` only.

## 4. Logs in release

`ApiClient` logs to **logcat** when `AppConfig.logApiInRelease == true`:

```bash
adb logcat | findstr /I AnajakAPI
```

Quick connectivity check: `curl -sI https://www.anajakhd.com/wp-json`

## 5. Turn off extra logging later

In `app_config.dart` set:

```dart
static const bool logApiInRelease = false;
```

after you confirm release traffic works.
