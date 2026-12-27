import 'package:go_router/go_router.dart';

import 'screens/beranda_screen.dart';
import 'screens/daftar_karyawan_screen.dart';
import 'screens/form_karyawan_screen.dart';
import 'screens/jadwal_mingguan_screen.dart';
import 'screens/presensi_screen.dart';
import 'screens/rekap_lembur_screen.dart';
import 'screens/tukar_shift_screen.dart';
import 'widgets/app_shell.dart';

/// Konfigurasi navigasi deklaratif menggunakan `go_router` (PRD §8).
///
/// - 4 tab utama menggunakan `StatefulShellRoute.indexedStack` (AppShell).
/// - Layar kontekstual (`/karyawan`, `/karyawan/tambah`, `/karyawan/edit/:id`,
///   `/tukar-shift`) tampil penuh dengan tombol kembali di header.
GoRouter createShiftMartRouter() {
  return GoRouter(
    initialLocation: '/beranda',
    routes: [
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          return AppShell(navigationShell: navigationShell);
        },
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/beranda',
                builder: (context, state) => const BerandaScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/jadwal',
                builder: (context, state) => const JadwalMingguanScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/presensi',
                builder: (context, state) => const PresensiScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/lembur',
                builder: (context, state) => const RekapLemburScreen(),
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: '/karyawan',
        builder: (context, state) => const DaftarKaryawanScreen(),
      ),
      GoRoute(
        path: '/karyawan/tambah',
        builder: (context, state) => const FormKaryawanScreen(),
      ),
      GoRoute(
        path: '/karyawan/edit/:id',
        builder: (context, state) {
          final id = int.tryParse(state.pathParameters['id'] ?? '');
          return FormKaryawanScreen(karyawanId: id);
        },
      ),
      GoRoute(
        path: '/tukar-shift',
        builder: (context, state) => const TukarShiftScreen(),
      ),
    ],
  );
}
