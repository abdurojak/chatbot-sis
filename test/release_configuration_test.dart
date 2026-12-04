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
    expect(
      manifest,
      contains(r'android:label="${sisAppLabel}"'),
    );
    expect(gradle, contains('"SIS Universitas Trisakti"'));
    expect(gradle, contains('applicationId = "id.ac.trisakti.sis.mobile.guardian"'));
  });

  test('iOS uses the permanent SIS identity and iOS 15', () {
    final project = read('ios/Runner.xcodeproj/project.pbxproj');
    final frameworkInfo = read('ios/Flutter/AppFrameworkInfo.plist');
    final info = read('ios/Runner/Info.plist');
    final podfile = read('ios/Podfile');

    expect(project, isNot(contains('com.example.chatbot')));
    expect(
      project,
      contains('PRODUCT_BUNDLE_IDENTIFIER = id.ac.trisakti.sis.mobile;'),
    );
    expect(
      project,
      contains(
        'PRODUCT_BUNDLE_IDENTIFIER = id.ac.trisakti.sis.mobile.RunnerTests;',
      ),
    );
    expect(
      RegExp(
        r'IPHONEOS_DEPLOYMENT_TARGET = 15\.0;',
      ).allMatches(project).length,
      3,
    );
    expect(frameworkInfo, contains('<string>15.0</string>'));
    expect(info, contains('<string>SIS Universitas Trisakti</string>'));
    expect(podfile, contains("platform :ios, '15.0'"));
    expect(podfile, contains('flutter_install_all_ios_pods'));
  });
}
