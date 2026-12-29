// Renders the real screens with sample data at store sizes.
// Run: flutter test tool/store_screenshots.dart
// Output: build/store-screenshots/<ios-6.9|play-phone>/<name>.png
// This tool runs under flutter test, so the test-only API is safe here.
// ignore_for_file: invalid_use_of_visible_for_testing_member
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:invoice_generator/data/draft_repository.dart';
import 'package:invoice_generator/logic/invoice.dart';
import 'package:invoice_generator/main.dart';

const sizes = {
  'ios-6.9': (Size(1320, 2868), 3.0),
  'play-phone': (Size(1080, 1920), 2.625),
};

Future<void> loadFonts() async {
  final dir =
      '${Platform.environment['FLUTTER_ROOT']}/bin/cache/artifacts/material_fonts';
  Future<ByteData> read(String name) async =>
      ByteData.sublistView(File('$dir/$name').readAsBytesSync());
  final roboto = FontLoader('Roboto')
    ..addFont(read('Roboto-Regular.ttf'))
    ..addFont(read('Roboto-Medium.ttf'))
    ..addFont(read('Roboto-Bold.ttf'));
  final icons = FontLoader('MaterialIcons')
    ..addFont(read('MaterialIcons-Regular.otf'));
  await roboto.load();
  await icons.load();
}

final _shot = GlobalKey();

Future<void> save(WidgetTester tester, String folder, String name) async {
  await tester.pumpAndSettle();
  final boundary =
      _shot.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  await tester.runAsync(() async {
    final image =
        await boundary.toImage(pixelRatio: tester.view.devicePixelRatio);
    final png = await image.toByteData(format: ui.ImageByteFormat.png);
    final file = File('build/store-screenshots/$folder/$name.png');
    file.parent.createSync(recursive: true);
    file.writeAsBytesSync(png!.buffer.asUint8List());
    image.dispose();
  });
}

void main() {
  setUpAll(loadFonts);

  for (final MapEntry(key: folder, value: (size, ratio)) in sizes.entries) {
    testWidgets('store screenshots $folder', (tester) async {
      tester.view
        ..physicalSize = size
        ..devicePixelRatio = ratio;
      addTearDown(tester.view.reset);
      SharedPreferences.setMockInitialValues({});
      await deviceDraftRepository.save(InvoiceDraft.fromJson({
        'number': 'INV-0042',
        'billTo': 'Riverside Studio',
        'discount': '5',
        'tax': '7',
        'items': [
          {'description': 'Website design', 'quantity': 1, 'unitPriceCents': 1200000},
          {'description': 'Extra page', 'quantity': 3, 'unitPriceCents': 150000},
        ],
      }));
      await tester.pumpWidget(
          RepaintBoundary(key: _shot, child: const InvoiceGeneratorApp()));
      await save(tester, folder, '1-invoice');
      await tester.drag(find.byType(ListView).first, const Offset(0, -900));
      await save(tester, folder, '2-preview');
      await tester.tap(find.text('About'));
      await save(tester, folder, '3-about');
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }
}
