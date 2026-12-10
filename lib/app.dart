import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'core/adaptive.dart';
import 'core/session.dart';
import 'core/theme.dart';
import 'features/auth/login_page.dart';
import 'features/barang/barang_form_page.dart';
import 'features/barang/barang_page.dart';
import 'features/dashboard/dashboard_page.dart';
import 'features/denda/denda_form_page.dart';
import 'features/denda/denda_page.dart';
import 'features/kasir/kasir_page.dart';
import 'features/nota/nota_page.dart';
import 'features/transaksi/transaksi_detail_page.dart';
import 'features/transaksi/transaksi_page.dart';

class _SessionListenable extends ChangeNotifier {
  void ping() => notifyListeners();
}

final routerProvider = Provider<GoRouter>((ref) {
  final listen = _SessionListenable();
  ref.listen(sessionProvider, (_, _) => listen.ping());
  ref.onDispose(listen.dispose);

  // Pindah menu tanpa transisi (dipakai puluhan kali per hari).
  Page<void> tab(Widget child) => NoTransitionPage(child: child);

  return GoRouter(
    initialLocation: '/kasir',
    refreshListenable: listen,
    redirect: (context, state) {
      final s = ref.read(sessionProvider);
      if (!s.ready) return state.matchedLocation == '/memuat' ? null : '/memuat';
      final diLogin = state.matchedLocation == '/masuk';
      if (!s.loggedIn) return diLogin ? null : '/masuk';
      if (diLogin || state.matchedLocation == '/memuat') return '/kasir';
      return null;
    },
    routes: [
      GoRoute(path: '/memuat', builder: (_, _) => const Scaffold(body: Center(child: CircularProgressIndicator()))),
      GoRoute(path: '/masuk', builder: (_, _) => const LoginPage()),
      ShellRoute(
        builder: (context, state, child) => AppShell(location: state.matchedLocation, child: child),
        routes: [
          GoRoute(path: '/kasir', pageBuilder: (_, _) => tab(const KasirPage())),
          GoRoute(path: '/transaksi', pageBuilder: (_, _) => tab(const TransaksiPage())),
          GoRoute(path: '/dashboard', pageBuilder: (_, _) => tab(const DashboardPage())),
          GoRoute(path: '/barang', pageBuilder: (_, _) => tab(const BarangPage())),
          GoRoute(path: '/denda', pageBuilder: (_, _) => tab(const DendaPage())),
        ],
      ),
      // Halaman penuh dengan transisi bawaan platform.
      GoRoute(
        path: '/transaksi/:id',
        builder: (_, s) => TransaksiDetailPage(id: int.parse(s.pathParameters['id']!)),
      ),
      GoRoute(path: '/nota/:id', builder: (_, s) => NotaPage(id: int.parse(s.pathParameters['id']!))),
      GoRoute(path: '/barang-form', builder: (_, s) => BarangFormPage(barang: s.extra as dynamic)),
      GoRoute(
        path: '/denda-form',
        builder: (_, s) {
          final e = s.extra;
          return DendaFormPage(denda: e is DendaFormArgs ? e.denda : null, transaksiId: e is DendaFormArgs ? e.transaksiId : null);
        },
      ),
    ],
  );
});

class JasKitaApp extends ConsumerWidget {
  const JasKitaApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => MaterialApp.router(
        title: 'JasKita',
        debugShowCheckedModeBanner: false,
        theme: buildTheme(),
        routerConfig: ref.watch(routerProvider),
        locale: const Locale('id', 'ID'),
        supportedLocales: const [Locale('id', 'ID'), Locale('en')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
      );
}
