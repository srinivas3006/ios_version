import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:vaaradhi/services/app_version.dart';
import 'package:vaaradhi/services/sharing/share_sheet_origin.dart';

void main() {
  testWidgets('service share origin remains inside a resized iPad window',
      (tester) async {
    tester.view.physicalSize = const Size(2048, 1536);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    final origin = ShareSheetOrigin.resolve();
    expect(origin.isEmpty, isFalse);
    expect(
        const Rect.fromLTWH(0, 0, 1024, 768).contains(origin.topLeft), isTrue);
    expect(const Rect.fromLTWH(0, 0, 1024, 768).contains(origin.bottomRight),
        isTrue);
    tester.view.physicalSize = const Size(768, 1536);
    expect(ShareSheetOrigin.resolve().center, const Offset(192, 384));
  });

  testWidgets('widget share origin uses its actual visible position',
      (tester) async {
    late BuildContext anchorContext;
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: Align(
      alignment: Alignment.topLeft,
      child: SizedBox(
          width: 100,
          height: 48,
          child: Builder(builder: (context) {
            anchorContext = context;
            return const Text('Share');
          })),
    ))));
    final origin = ShareSheetOrigin.resolve(anchorContext);
    expect(origin.width, 100);
    expect(origin.height, 48);
    expect(origin.topLeft, Offset.zero);
  });

  test('registration version comes from installed package metadata', () async {
    PackageInfo.setMockInitialValues(
        appName: 'Vaaradhi',
        packageName: 'com.vaaradhi.vaaradhi',
        version: '2.3.4',
        buildNumber: '99',
        buildSignature: '');
    expect(await AppVersion.read(), '2.3.4');
  });
}
