import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:shiftmart/constants/app_theme.dart';
import 'package:shiftmart/providers/shiftmart_provider.dart';
import 'package:shiftmart/router.dart';
import 'package:shiftmart/services/database_service.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    ShiftMartTheme.useGoogleFonts = false;
  });

  testWidgets('ShiftMart memuat Beranda dan navigasi tab utama berjalan normal',
      (tester) async {
    late DatabaseService db;
    late ShiftMartProvider provider;

    await tester.runAsync(() async {
      db = DatabaseService(
        databaseFactoryOverride: databaseFactoryFfi,
        databasePathOverride: inMemoryDatabasePath,
      );
      provider = ShiftMartProvider(databaseService: db);
      await provider.loadAll();
    });

    await tester.pumpWidget(
      ChangeNotifierProvider<ShiftMartProvider>.value(
        value: provider,
        child: MaterialApp.router(
          theme: ShiftMartTheme.lightTheme(),
          routerConfig: createShiftMartRouter(),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));

    expect(find.text('Halo, Kepala Toko'), findsOneWidget);
    expect(find.text('Selamat Datang di ShiftMart'), findsOneWidget);
    expect(find.text('Beranda'), findsOneWidget);
    expect(find.text('Jadwal'), findsOneWidget);
    expect(find.text('Presensi'), findsOneWidget);
    expect(find.text('Lembur'), findsOneWidget);

    await tester.runAsync(() async {
      await db.close();
    });
  });
}
