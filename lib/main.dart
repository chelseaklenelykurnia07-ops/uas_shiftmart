import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'constants/app_theme.dart';
import 'providers/shiftmart_provider.dart';
import 'router.dart';
import 'services/database_service.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  DatabaseService.ensureDesktopInitialized();

  runApp(const ShiftMartApp());
}

class ShiftMartApp extends StatefulWidget {
  const ShiftMartApp({super.key});

  @override
  State<ShiftMartApp> createState() => _ShiftMartAppState();
}

class _ShiftMartAppState extends State<ShiftMartApp> {
  late final _router = createShiftMartRouter();

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<ShiftMartProvider>(
      create: (_) => ShiftMartProvider()..loadAll(),
      child: MaterialApp.router(
        title: 'ShiftMart',
        debugShowCheckedModeBanner: false,
        theme: ShiftMartTheme.lightTheme(),
        routerConfig: _router,
      ),
    );
  }
}
