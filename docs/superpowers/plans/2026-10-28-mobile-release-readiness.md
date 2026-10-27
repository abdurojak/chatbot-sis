# SIS Mobile Release Readiness Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Make the SIS Flutter project release-configured for Android and iOS with the permanent identity `id.ac.trisakti.sis.mobile`, iOS 15 minimum support, native iOS dependency integration, and non-debug Android release signing.

**Architecture:** Keep store identity and platform build settings in their native project files while continuing to source app versioning from `pubspec.yaml`. Add a repository-level configuration test that reads the platform files directly, so accidental reversion to placeholder identifiers, iOS 13, or debug release signing fails in CI before a store build.

**Tech Stack:** Flutter 3.41, Dart tests, Android Gradle Kotlin DSL, Kotlin, Xcode project configuration, CocoaPods.

---

## File Structure

- Create `test/release_configuration_test.dart`: regression assertions for permanent IDs, iOS 15, app names, CocoaPods integration, and Android release signing.
- Modify `android/app/build.gradle.kts`: permanent Android identity and guarded upload-key signing.
- Modify `android/app/src/main/AndroidManifest.xml`: release display name while retaining cleartext access required by the current chatbot endpoint at `http://103.28.161.71:5005`.
- Move `android/app/src/main/kotlin/com/example/chatbot/MainActivity.kt` to `android/app/src/main/kotlin/id/ac/trisakti/sis/mobile/MainActivity.kt`: align the native Kotlin package with the namespace.
- Create `android/key.properties.example`: document required local signing keys without secrets.
- Modify `android/.gitignore`: continue excluding signing credentials and keystores.
- Create `ios/Podfile`: restore Flutter plugin dependency integration for Flutter 3.41.
- Modify `ios/Flutter/AppFrameworkInfo.plist`: set framework minimum OS to 15.0.
- Modify `ios/Runner.xcodeproj/project.pbxproj`: set deployment target, app bundle IDs, and test bundle IDs.
- Modify `ios/Runner/Info.plist`: set the public display name.
- Create `docs/MOBILE_RELEASE.md`: concise Android and Mac/iOS release runbook.

### Task 1: Add Release Configuration Regression Test

**Files:**
- Create: `test/release_configuration_test.dart`

- [ ] **Step 1: Write the failing configuration test**

Create a test that loads native files from the repository root and asserts:

```dart
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  String read(String path) => File(path).readAsStringSync();

  test('Android uses the permanent SIS identity and release signing', () {
    final gradle = read('android/app/build.gradle.kts');
    final manifest = read('android/app/src/main/AndroidManifest.xml');

    expect(gradle, contains('namespace = "id.ac.trisakti.sis.mobile"'));
    expect(gradle, contains('applicationId = "id.ac.trisakti.sis.mobile"'));
    expect(gradle, contains('signingConfigs.getByName("release")'));
    expect(gradle, isNot(contains('signingConfigs.getByName("debug")')));
    expect(manifest, contains('android:label="SIS Universitas Trisakti"'));
  });

  test('iOS uses the permanent SIS identity and iOS 15', () {
    final project = read('ios/Runner.xcodeproj/project.pbxproj');
    final frameworkInfo = read('ios/Flutter/AppFrameworkInfo.plist');
    final info = read('ios/Runner/Info.plist');
    final podfile = read('ios/Podfile');

    expect(project, isNot(contains('com.example.chatbot')));
    expect(project, contains('PRODUCT_BUNDLE_IDENTIFIER = id.ac.trisakti.sis.mobile;'));
    expect(project, contains('PRODUCT_BUNDLE_IDENTIFIER = id.ac.trisakti.sis.mobile.RunnerTests;'));
    expect(RegExp(r'IPHONEOS_DEPLOYMENT_TARGET = 15\.0;').allMatches(project).length, 3);
    expect(frameworkInfo, contains('<string>15.0</string>'));
    expect(info, contains('<string>SIS Universitas Trisakti</string>'));
    expect(podfile, contains("platform :ios, '15.0'"));
    expect(podfile, contains('flutter_install_all_ios_pods'));
  });
}
```

- [ ] **Step 2: Run the test and verify the expected failure**

Run: `flutter test test/release_configuration_test.dart`

Expected: FAIL because the native projects still contain `com.example.chatbot`, iOS 13.0, debug release signing, and no `ios/Podfile`.

- [ ] **Step 3: Commit the red test**

```powershell
git add test/release_configuration_test.dart
git commit -m "test: lock mobile release configuration"
```

### Task 2: Configure iOS 15 and Native Plugin Integration

**Files:**
- Create: `ios/Podfile`
- Modify: `ios/Flutter/AppFrameworkInfo.plist`
- Modify: `ios/Runner.xcodeproj/project.pbxproj`
- Modify: `ios/Runner/Info.plist`

- [ ] **Step 1: Add the standard Flutter 3.41 CocoaPods integration**

Create `ios/Podfile` with platform 15.0, Flutter root discovery from `Generated.xcconfig`, `podhelper`, `flutter_ios_podfile_setup`, the Runner target, `flutter_install_all_ios_pods`, and `flutter_additional_ios_build_settings` in `post_install`.

- [ ] **Step 2: Update every iOS deployment target and bundle identifier**

Replace all three `IPHONEOS_DEPLOYMENT_TARGET = 13.0;` entries with `15.0`, all Runner `com.example.chatbot` identifiers with `id.ac.trisakti.sis.mobile`, and test identifiers with `id.ac.trisakti.sis.mobile.RunnerTests`.

- [ ] **Step 3: Update iOS framework metadata and display name**

Set `MinimumOSVersion` to `15.0` in `AppFrameworkInfo.plist` and `CFBundleDisplayName` to `SIS Universitas Trisakti` in `Info.plist`.

- [ ] **Step 4: Run the focused test and observe only Android assertions remaining**

Run: `flutter test test/release_configuration_test.dart`

Expected: the iOS test passes; Android test still fails.

- [ ] **Step 5: Commit the iOS configuration**

```powershell
git add ios/Podfile ios/Flutter/AppFrameworkInfo.plist ios/Runner.xcodeproj/project.pbxproj ios/Runner/Info.plist
git commit -m "fix: prepare iOS 15 release configuration"
```

### Task 3: Configure Android Identity and Upload Signing

**Files:**
- Modify: `android/app/build.gradle.kts`
- Modify: `android/app/src/main/AndroidManifest.xml`
- Delete: `android/app/src/main/kotlin/com/example/chatbot/MainActivity.kt`
- Create: `android/app/src/main/kotlin/id/ac/trisakti/sis/mobile/MainActivity.kt`
- Create: `android/key.properties.example`

- [ ] **Step 1: Add guarded signing-property loading**

Load `android/key.properties` using `java.util.Properties`. Create the `release` signing config only when the file exists and require non-empty `storeFile`, `storePassword`, `keyAlias`, and `keyPassword` for any release task.

- [ ] **Step 2: Apply the permanent Android identity**

Set both `namespace` and `applicationId` to `id.ac.trisakti.sis.mobile`, retain Java 17 and the Flutter-provided SDK values, and point the release build type only to the `release` signing configuration.

- [ ] **Step 3: Move the activity to the matching Kotlin package**

Create:

```kotlin
package id.ac.trisakti.sis.mobile

import io.flutter.embedding.android.FlutterFragmentActivity

class MainActivity : FlutterFragmentActivity()
```

Remove the old package-path file.

- [ ] **Step 4: Set the Android display name**

Change `android:label` to `SIS Universitas Trisakti`. Preserve INTERNET, CAMERA, USE_BIOMETRIC, and the current cleartext setting because `lib/chat_screen.dart` still calls `http://103.28.161.71:5005`.

- [ ] **Step 5: Add a secret-free signing template**

Create `android/key.properties.example` containing blank `storePassword`, `keyPassword`, `keyAlias=upload`, and `storeFile` fields. Do not commit an actual keystore or populated `key.properties`.

- [ ] **Step 6: Run the focused configuration test**

Run: `flutter test test/release_configuration_test.dart`

Expected: PASS.

- [ ] **Step 7: Commit the Android configuration**

```powershell
git add android/app/build.gradle.kts android/app/src/main/AndroidManifest.xml android/app/src/main/kotlin android/key.properties.example
git commit -m "fix: configure Android release identity and signing"
```

### Task 4: Provision Local Upload Key and Verify Release Bundle

**Files:**
- Local ignored file: `android/key.properties`
- Local external secret: `D:/Koding/Flutter/chatbot-sis/release-secrets/sis-mobile-upload-keystore.jks`
- Create: `docs/MOBILE_RELEASE.md`

- [ ] **Step 1: Generate the institutional upload key when none exists**

Use `keytool -genkeypair` with alias `upload`, RSA 4096, SHA-256, a long validity, and credentials generated locally. Save the keystore outside the repository under `release-secrets`. Never print its passwords.

- [ ] **Step 2: Configure the ignored local signing file**

Create `android/key.properties` with the absolute keystore path and generated credentials. Verify that Git ignores both the credentials and `.jks` file.

- [ ] **Step 3: Build the signed Android App Bundle**

Run: `flutter build appbundle --release`

Expected: exit 0 and `build/app/outputs/bundle/release/app-release.aab` exists.

- [ ] **Step 4: Verify artifact identity and signing**

Use `keytool -printcert -jarfile build/app/outputs/bundle/release/app-release.aab` and Android bundle tooling to verify package `id.ac.trisakti.sis.mobile`, version code, version name, and upload certificate fingerprint. Record only non-secret fingerprints and checksums.

- [ ] **Step 5: Write the release runbook**

Document Android verification/upload commands and the Mac steps: `flutter clean`, `flutter pub get`, `cd ios`, `pod install --repo-update`, open `Runner.xcworkspace`, select the Apple team with automatic signing, and build/archive. Explicitly state that Windows cannot prove an iOS archive succeeds.

- [ ] **Step 6: Commit the runbook**

```powershell
git add docs/MOBILE_RELEASE.md
git commit -m "docs: add SIS mobile release runbook"
```

### Task 5: Full Verification, Integration, and Push

**Files:**
- Verify all committed release files.

- [ ] **Step 1: Run complete verification in the worktree**

Run sequentially:

```powershell
flutter pub get
flutter analyze
flutter test
flutter build appbundle --release
```

Expected: all commands exit 0; all tests pass; release AAB is generated.

- [ ] **Step 2: Review the release diff against the approved spec**

Run `git diff main...HEAD --check` and `git diff --stat main...HEAD`. Confirm no user feature files or secrets are included.

- [ ] **Step 3: Integrate without overwriting local work**

Merge the feature branch into `main` only after confirming the main worktree's unrelated modifications remain untouched. Resolve no conflict by discarding user changes.

- [ ] **Step 4: Re-run configuration test and Android build on integrated main**

Run the focused configuration test, full tests, analyze, and release AAB build from the integrated tree using the local signing credentials.

- [ ] **Step 5: Push**

Run: `git push origin main`

Expected: remote `main` advances to the verified integration commit.
