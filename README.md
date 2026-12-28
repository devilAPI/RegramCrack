# RegramCrack

[![Build](https://github.com/devilAPI/RegramCrack/actions/workflows/build.yml/badge.svg)](https://github.com/devilAPI/RegramCrack/actions/workflows/build.yml)

Source and CI build pipeline for `RegramCrack.dylib`, a **multiversion** tweak for **Regram 7.4.1** running inside Instagram 458.0.0.

RegramCrack is multiversion. The current build targets Regram 7.4.1 / Instagram 458.0.0 and does not gate activation on a specific app or tweak version.

- **Target:** Regram 7.4.1 / Instagram 458.0.0 (`com.burbn.instagram`), arm64
- **Minimum iOS:** 16.3
- **Output:** `RegramCrack.dylib`, plus rootful and rootless `.deb` packages
- **Install name:** `@executable_path/RegramCrack.dylib`

At load, the tweak always attempts activation and attaches runtime hooks for whichever Regram classes and methods are present. There is no version or method signature check; missing hooks are skipped and retried. No fixed offsets or code-byte checks are tied to a single build, so compatible Regram releases remain supported.

## Download

Get prebuilt artifacts from [Releases](https://github.com/devilAPI/RegramCrack/releases), or open the latest successful GitHub Actions run and download its `RegramCrack-<sha>` artifact.

Each release contains:

- `RegramCrack.dylib`
- `com.devilapi.regamcrack_<version>_iphoneos-arm.deb` (rootful)
- `com.devilapi.regamcrack_<version>_iphoneos-arm64.deb` (rootless, `/var/jb`)
- `SHA256SUMS`

## Build locally

Build requirements:

- macOS with Xcode, or Linux with `clang`, `ld64.lld`, and an iPhoneOS SDK
- `ldid` (Procursus build recommended; or `codesign` on macOS)

```sh
./build.sh
# output: build/RegramCrack.dylib
```

On Linux, point `IOS_SDK` at an iPhoneOS SDK and optionally set `LDID`:

```sh
IOS_SDK=/path/to/iPhoneOS.sdk LDID=/path/to/ldid ./build.sh
```

Build the `.deb` packages on Debian/Ubuntu with:

```sh
./scripts/package-deb.sh build/RegramCrack.dylib dist 1.0.0
```

## CI

`.github/workflows/build.yml`:

- builds and ad-hoc signs the dylib on every push and pull request
- packages rootful and rootless `.deb` files and uploads the artifacts
- when a `v*` tag is pushed, creates a GitHub Release with the dylib, `.deb` files, and `SHA256SUMS`

## Inject into an IPA

Use an IPA signing tool that supports dylib injection, such as Feather/ESign on-device or Sideloadly on desktop.

1. Import your Regram 7.4.1 IPA into the tool.
2. Choose **Inject Dylib** / **Tweak Injection**.
3. Select `RegramCrack.dylib`. If your tool asks for a tweak package instead, use the matching `.deb`.
4. Remove any older RegramCrack entry from the injection list.
5. Sign and install the IPA, then force-quit and relaunch the app.

The app bundle is `Payload/Instagram.app`, so the injected dylib should end up at `Payload/Instagram.app/RegramCrack.dylib`. Keep the filename `RegramCrack.dylib` because the binary's install name is `@executable_path/RegramCrack.dylib`.

## Use with LiveContainer

1. Open LiveContainer, tap **+**, and import the Regram 7.4.1 IPA.
2. Open the app's menu and choose the tweak/dylib injection option.
3. Import `RegramCrack.dylib`. Delete any older RegramCrack copies first so only one copy is loaded.
4. Launch the app from LiveContainer. Force-quit LiveContainer and reopen it if you added the dylib while the app was running.

## Install a `.deb` (jailbroken devices)

Install the package with Sileo, Zebra, Filza, or `dpkg`, then relaunch the app:

- Rootful: `com.devilapi.regamcrack_<version>_iphoneos-arm.deb`
- Rootless: `com.devilapi.regamcrack_<version>_iphoneos-arm64.deb`

The package places `RegramCrack.dylib` and its filter plist in `Library/MobileSubstrate/DynamicLibraries` (under `/var/jb` for rootless).
