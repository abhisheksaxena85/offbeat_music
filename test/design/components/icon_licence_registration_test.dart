// WI-018 (owner decision 2026-11-30): the app registers the Lucide icon
// licence next to the font licence, so both show on the licence page.
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:offbeat_music/app/app.dart';
import 'package:offbeat_music/design/icons/icon_licences.dart';
import 'package:offbeat_music/design/theme/font_licences.dart';

void main() {
  testWidgets('OffbeatApp registers the Lucide and Bricolage licences', (
    tester,
  ) async {
    await tester.pumpWidget(const ProviderScope(child: OffbeatApp()));
    await tester.pumpAndSettle();
    final entries = await tester.runAsync(
      () => LicenseRegistry.licenses.toList(),
    );
    final lucide = entries!.where(
      (e) => e.packages.contains(lucideLicencePackage),
    );
    expect(lucide, hasLength(1));
    final text = lucide.single.paragraphs.map((p) => p.text).join('\n');
    expect(text, contains('ISC License'));
    expect(
      entries.where((e) => e.packages.contains(bricolageLicencePackage)),
      hasLength(1),
    );
  });
}
