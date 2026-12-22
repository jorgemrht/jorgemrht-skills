# Upload checks and the built app

Checks that App Store Connect makes on the binary, before a person sees it, and how to read them from a build. Read
[SKILL.md](../SKILL.md) first.

## Build and read the product

Build Release for a generic device without signing, in a folder of your own, then read what ships:

```sh
OUT=$(mktemp -d)
xcodebuild -scheme "<scheme>" -configuration Release -destination 'generic/platform=iOS' \
  -derivedDataPath "$OUT" CODE_SIGNING_ALLOWED=NO build
find "$OUT/Build/Products" -maxdepth 2 -name '*.app'   # a scheme can build several, such as a watch app
APP="<path of the app you submit>"

find "$APP" -name Info.plist | while read -r plist; do echo "== $plist"; plutil -p "$plist"; done
find "$APP" -name PrivacyInfo.xcprivacy -exec plutil -lint {} \; -exec plutil -p {} \;
```

- A package product's `_*.bundle` inside the app carries that package's manifest: match them with the SDK list below.
- Entitlements are not in an unsigned build. Read each target's `CODE_SIGN_ENTITLEMENTS` file; in a signed archive,
  `codesign -d --entitlements - --xml "$APP" | plutil -p -`.
- `xcodebuild -showBuildSettings -json` gives the settings per target when the project does not build.
- Xcode's own check is **Validate App** in the Organizer, or `xcrun altool --validate-app <file>` with the sign-in
  options that `xcrun altool --help` lists. Both sign in to the user's account: suggest it and let the user run it.
  In the Organizer, **Generate Privacy Report** on the archive lists the merged manifests.

## Toolchain and versions

| Check | Rule on October 16, 2026 |
|---|---|
| Xcode and SDK (iOS, iPadOS, tvOS, visionOS, watchOS) | Xcode 26 or later with a version 26 SDK, since April 28, 2026 |
| Deployment target, iOS and iPadOS | iOS 13 or later, since September 9, 2026 |
| Mac app architectures (`lipo -archs`) | Include `arm64`: macOS 27 is the last release that runs [Intel-only apps](https://developer.apple.com/news/?id=w5ngl9k2) on Apple silicon |
| On-Demand Resources | From early 2027 [not accepted](https://developer.apple.com/help/app-store-connect/release-notes/) in new apps or in apps that never used them: use Background Assets |
| `DTSDKName`, `DTXcode` in the built `Info.plist` | Show what the binary was really built with |
| `CFBundleShortVersionString`, `CFBundleVersion` | Present in every bundle, and the same in the app and its extensions |

The dates move: read [Upcoming Requirements](https://developer.apple.com/news/upcoming-requirements/) and use what it says.

## Launch screen and scenes

- **Launch screen** (iPhone and iPad): built with the iOS 27 SDK or later, the app needs one of
  `UILaunchStoryboardName`, `UILaunchStoryboards`, `UILaunchScreen` or `UILaunchScreens` in its built `Info.plist`, or the
  upload fails with **ITMS-90870**
  ([TN3208](https://developer.apple.com/documentation/technotes/tn3208-preparing-your-apps-launch-screen-to-meet-app-store-requirements)).
  Xcode's template sets it through `INFOPLIST_KEY_UILaunchScreen_Generation`, so look in the product, not in the file.
- **Scenes**: Apple requires the scene life cycle for UIKit apps built with the 27 SDKs, and says the app does not
  launch without it: it crashes at once, and the log says "UIScene life cycle is required for apps built with this SDK"
  ([TN3187](https://developer.apple.com/documentation/technotes/tn3187-migrating-to-the-uikit-scene-based-life-cycle)).
  A SwiftUI `App` already has it. For a UIKit app look for `UIApplicationSceneManifest` or
  `application(_:configurationForConnecting:options:)`, and launch it to be sure.
- **`UIRequiresFullScreen`** is deprecated and from 27 no longer stops resizing: not a rejection, but test the layout
  ([TN3192](https://developer.apple.com/documentation/technotes/tn3192-migrating-your-app-from-the-deprecated-uirequiresfullscreen-key)).

## Privacy manifest

- **Required reason APIs** (iOS, iPadOS, tvOS, visionOS, watchOS; not macOS): App Store Connect does not accept an app
  that uses one without declaring why
  ([Describing use of required reason API](https://developer.apple.com/documentation/bundleresources/describing-use-of-required-reason-api)).
  **Each bundle with an executable or dynamic library that uses one needs its own `PrivacyInfo.xcprivacy`**, in its
  resources, with that exact name.

| `NSPrivacyAccessedAPICategory…` | In code | Reasons |
|---|---|---|
| `UserDefaults` | `UserDefaults`, and `@AppStorage`, which stores in it | `CA92.1` only this app; `1C8F.1` shared in an App Group; `C56D.1` SDK wrapper; `AC6B.1` MDM managed configuration |
| `FileTimestamp` | `creationDate`, `modificationDate`, `fileModificationDate`, `contentModificationDateKey`, `creationDateKey`, `stat`, `fstat`, `lstat`, `getattrlist` | `C617.1` files in the app, group or CloudKit container; `3B52.1` files the user picked; `DDA9.1` shown to the user; `0A2A.1` SDK wrapper |
| `SystemBootTime` | `systemUptime`, `mach_absolute_time()` | `35F9.1` elapsed time inside the app; `8FFB.1` absolute times of app events; `3D61.1` optional bug report |
| `DiskSpace` | `volumeAvailableCapacity…Key`, `volumeTotalCapacityKey`, `systemFreeSize`, `systemSize`, `statfs`, `statvfs` | `E174.1` check space before writing; `85F4.1` shown to the user; `7D9E.1` optional bug report; `B728.1` health research |
| `ActiveKeyboards` | `activeInputModes` | `3EC4.1` custom keyboard app; `54BD.1` interface that adapts to the keyboard |

- Pick the reason that is true, from its full text on
  [NSPrivacyAccessedAPIType](https://developer.apple.com/documentation/bundleresources/app-privacy-configuration/nsprivacyaccessedapitypes/nsprivacyaccessedapitype):
  most forbid sending the value off the device.
- **An invalid manifest fails too** (**ITMS-91056**,
  [TN3181](https://developer.apple.com/documentation/technotes/tn3181-debugging-invalid-privacy-manifest)): `plutil -lint`
  only proves it is a plist. Check that each category has at least one of its own reasons, and that
  `NSPrivacyTracking` is a Boolean: with `true`, `NSPrivacyTrackingDomains` lists at least one domain with no path or
  trailing slash; with `false`, a list that has domains is invalid, and the fix is to remove the key. An empty list is not on
  Apple's list of errors.
- **`NSPrivacyTracking: true`** makes requests to the listed domains fail until the user allows tracking.
- **SDKs on Apple's list** (Firebase, GoogleSignIn, Alamofire, Kingfisher, Lottie, RxSwift, SDWebImage and others, and
  anything that repackages them) must bring a manifest, and a signature when they are binary, in a new app or in an
  update that adds them
  ([list](https://developer.apple.com/support/third-party-SDK-requirements/)). An SDK outside the list still needs one if
  it uses a required reason API. Fix it by updating the SDK, not by writing its reasons in the app's manifest.

A minimal manifest for an app that only stores settings:

```xml
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>NSPrivacyAccessedAPITypes</key>
    <array>
        <dict>
            <key>NSPrivacyAccessedAPIType</key>
            <string>NSPrivacyAccessedAPICategoryUserDefaults</string>
            <key>NSPrivacyAccessedAPITypeReasons</key>
            <array><string>CA92.1</string></array>
        </dict>
    </array>
</dict>
</plist>
```

## Purpose strings

- Code that references a protected API with no purpose string fails with **ITMS-90683**, even when only an SDK
  references it, or when an entitlement allows it
  ([Requesting access to protected resources](https://developer.apple.com/documentation/uikit/requesting-access-to-protected-resources)).
  Without the string the app can also crash when it asks.
- It must not be blank, must be under 4,000 bytes, and must exist in every localization the app supports
  (`InfoPlist.xcstrings`, or the localized `InfoPlist.strings`).
- Its wording is reviewed by a person: see [privacy.md](privacy.md), permissions.

## Other declarations

- **Capabilities match the code.** An entitlement nobody uses, or a `UIBackgroundModes` value with no code behind it,
  invites questions: background services only for their intended purpose (2.5.4).
- **Game Center** needs its entitlement and its setup in App Store Connect before submitting.
- **`UIRequiredDeviceCapabilities`** only for hardware the app cannot work without. It is not a way to keep the app off
  a device.
- **Export compliance**: `ITSAppUsesNonExemptEncryption` saves the questions at each upload. With `YES`, Apple may ask
  for documents and a code
  ([Complying with encryption export regulations](https://developer.apple.com/documentation/security/complying-with-encryption-export-regulations)).
- **macOS**: no file may carry the `com.apple.quarantine` attribute (`xattr -lr "$APP" | grep com.apple.quarantine`); the app is sandboxed
  (2.4.5). More in [content-and-design.md](content-and-design.md), Mac App Store.
