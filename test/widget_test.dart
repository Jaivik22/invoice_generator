import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:invoice_generator/main.dart';
import 'package:invoice_generator/model/invoice_info.dart';

void main() {
  setUpAll(() async {
    final dir = Directory.systemTemp.createTempSync('biller_pro_test_');
    Hive.init(dir.path);
    if (!Hive.isAdapterRegistered(0)) {
      Hive.registerAdapter(InvoiceInfoAdapter());
    }
  });

  testWidgets('Biller Pro home screen smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(const MyApp());
    await tester.pump();

    expect(find.text('Biller Pro'), findsOneWidget);
    expect(find.text('Overview'), findsOneWidget);
    expect(find.text('Chat Bill'), findsOneWidget);
  });
}
