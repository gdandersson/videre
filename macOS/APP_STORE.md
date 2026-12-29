# Mac App Store preparation

Videre's bundle build is universal (arm64 and x86_64), requires macOS 13 or later,
and enables App Sandbox. Its entitlements allow only read access to user-selected
files/folders and printing. There is no network or broad filesystem entitlement.

## File access and testing

`sh scripts/build-app.sh` creates an ad hoc signed, sandboxed app for local testing.
Launch `.build/Videre.app` through Finder or `open .build/Videre.app` to test the
bundle; the raw SwiftPM executable does not have the bundle's sandbox signature.

- Launch without a document: Open Image appears; cancel leaves the menu available.
- Open an image with Cmd+O or Finder's Open With: the image displays without
  scanning its parent folder. Open an image outside the previously selected folder
  to check that the navigation set resets to that image.
- Open Folder with Cmd+Shift+O: choose a folder containing several supported images.
  Left/right navigate in natural filename order and wrap at the ends. Hidden
  files, subfolders, and unsupported extensions are excluded.
- Cancel either dialog, select an empty folder, or encounter a load error:
  the current image remains available. Escape in a file picker cancels the picker.
- Switch folders repeatedly, then check zoom, full screen, image info, Cmd+C,
  and Cmd+P. Copy/paste must preserve image resolution; printing requires the
  sandbox printing entitlement.
- Quit and relaunch: no previous file/folder permission is restored. Select a
  folder again to authorize navigation.
- Test both Intel and Apple silicon Macs and the oldest supported macOS before
  release; local unit tests cannot validate actual sandbox permission grants.

Security-scoped resources stay open while the selected image or folder is active
and are released when switching to another selection or quitting. No persistent
bookmarks are stored.

## Developer account and signing

1. Enroll in the Apple Developer Program and register an explicit macOS App ID.
   The current bundle ID is `com.videre.viewer`; change `macOS/Info.plist` if that
   ID is unavailable to your team. Use the same ID in App Store Connect.
2. Install an **Apple Distribution** application signing certificate and a
   **Mac Installer Distribution** certificate (Keychain may display the latter
   as `3rd Party Mac Developer Installer: …`). Their private keys must be present.
3. Generate a **Mac App Store distribution provisioning profile** for that App ID
   and certificate. Download it outside the repository. Do not commit credentials,
   certificates, private keys, or provisioning profiles.
4. Build the upload package with the exact identities from your Keychain:

   ```sh
   CODE_SIGN_IDENTITY='Apple Distribution: Your Name (TEAMID)' \
   INSTALLER_SIGN_IDENTITY='3rd Party Mac Developer Installer: Your Name (TEAMID)' \
   PROVISIONING_PROFILE_PATH='/absolute/path/Videre.provisionprofile' \
   APP_VERSION='1.0.0' BUILD_NUMBER='1' \
   sh scripts/package-app-store.sh
   ```

   The script checks the profile's macOS platform and App ID and rejects development
   or device-limited profiles, embeds the profile, adds its application/team identifiers to the
   sandbox entitlements, signs the universal app, verifies its signature, and
   checks the signing authority/team, and creates `.build/Videre-MacAppStore.pkg`
   with a signed installer package. The app records the actual Xcode/SDK metadata.
   Increment `BUILD_NUMBER` for each upload. The script does not upload anything.
   Final certificate/profile eligibility and expiry are checked by Apple's upload
   validation; local signature verification is not a substitute.

The build script uses SwiftPM's native build system to preserve the SDK version
in both executable slices on the installed toolchain. Newer SwiftPM versions mark
that build system deprecated; if it is removed, update the build workflow and
verify both slices with `xcrun vtool -show-build` before uploading.

## App Store Connect and review

- Create the macOS app record with the matching bundle ID and version.
- Supply the name, description, keywords, photography category, screenshots,
  support URL, privacy policy URL, age rating, pricing/availability, export
  compliance answers, and review contact details.
- Review app privacy disclosures against the shipped code. The current source
  processes user-selected images locally and has no analytics, accounts, or
  network requests. Publish an accurate privacy policy describing that behavior.
- Upload the signed `.pkg` with Apple's Transporter app, resolve validation
  issues, and test the processed build through TestFlight before submitting it
  for App Review. Explain in review notes that Open Folder authorizes image
  navigation and that permissions are not persisted between sessions.
- Store-signed apps are tested through TestFlight/the store; use a development
  signing identity and development profile for signed local development if needed.
  A Mac App Store distribution build is not a direct-download release.

No separate notarization submission is needed for Mac App Store distribution.
Apple's review and upload validation remain required; this repository setup does
not imply approval or submission.

References:

- [Configuring App Sandbox](https://developer.apple.com/documentation/xcode/configuring-the-macos-app-sandbox)
- [Sandbox file access](https://developer.apple.com/documentation/security/accessing-files-from-the-macos-app-sandbox)
- [Distribution signing](https://developer.apple.com/documentation/xcode/creating-distribution-signed-code-for-the-mac/)
- [Packaging Mac software](https://developer.apple.com/documentation/xcode/packaging-mac-software-for-distribution)
