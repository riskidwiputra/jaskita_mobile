import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../features/transaksi/transaksi_data.dart';
import 'session.dart';
import 'theme.dart';
import 'widgets.dart';

/// Breakpoint Material 3: HP < 600, tablet ringkas 600–839, tablet lebar >= 840.
enum Ukuran { hp, ringkas, lebar }

Ukuran ukuranLayar(BuildContext context) {
  final w = MediaQuery.sizeOf(context).width;
  return w >= 840 ? Ukuran.lebar : (w >= 600 ? Ukuran.ringkas : Ukuran.hp);
}

bool isHp(BuildContext context) => ukuranLayar(context) == Ukuran.hp;

class NavItem {
  const NavItem(this.path, this.label, this.icon);
  final String path, label;
  final IconData icon;
}

const navItems = [
  NavItem('/kasir', 'Kasir sewa', Icons.point_of_sale_rounded),
  NavItem('/transaksi', 'Transaksi', Icons.receipt_long_rounded),
  NavItem('/dashboard', 'Dashboard', Icons.bar_chart_rounded),
  NavItem('/barang', 'Barang', Icons.checkroom_rounded),
  NavItem('/denda', 'Denda', Icons.gavel_rounded),
];

/// Kerangka utama: sidebar (tablet) atau navigasi bawah (HP). Pindah menu instan.
class AppShell extends ConsumerWidget {
  const AppShell({super.key, required this.location, required this.child});
  final String location;
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ukuran = ukuranLayar(context);
    final idx = navItems.indexWhere((n) => location.startsWith(n.path)).clamp(0, navItems.length - 1);
    final aktif = ref.watch(jumlahTransaksiProvider).value?['aktif'] ?? 0;

    if (ukuran == Ukuran.hp) {
      return Scaffold(
        body: child,
        bottomNavigationBar: NavigationBarTheme(
          data: NavigationBarThemeData(
            backgroundColor: JK.card,
            indicatorColor: JK.blueSoft,
            labelTextStyle: WidgetStateProperty.resolveWith((s) => TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: s.contains(WidgetState.selected) ? JK.blueText : JK.muted)),
          ),
          child: NavigationBar(
            height: 68,
            selectedIndex: idx,
            animationDuration: Duration.zero,
            onDestinationSelected: (i) => context.go(navItems[i].path),
            destinations: [
              for (final n in navItems)
                NavigationDestination(
                  icon: n.path == '/transaksi' && aktif > 0
                      ? Badge(label: Text('$aktif'), child: Icon(n.icon, color: JK.muted))
                      : Icon(n.icon, color: JK.muted),
                  selectedIcon: Icon(n.icon, color: JK.blueText),
                  label: n.label == 'Kasir sewa' ? 'Kasir' : n.label,
                ),
            ],
          ),
        ),
      );
    }

    final lebar = ukuran == Ukuran.lebar;
    return Scaffold(
      body: Row(children: [
        _Sidebar(lebar: lebar, idx: idx, aktif: aktif),
        Expanded(child: child),
      ]),
    );
  }
}

class _Sidebar extends ConsumerWidget {
  const _Sidebar({required this.lebar, required this.idx, required this.aktif});
  final bool lebar;
  final int idx, aktif;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(sessionProvider);
    return Container(
      width: lebar ? 232 : 84,
      color: JK.sidebar,
      child: SafeArea(
        right: false,
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: lebar ? 16 : 12, vertical: 20),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Row(mainAxisAlignment: lebar ? MainAxisAlignment.start : MainAxisAlignment.center, children: [
              Container(
                width: 40,
                height: 40,
                alignment: Alignment.center,
                decoration: BoxDecoration(color: JK.blue, borderRadius: BorderRadius.circular(12)),
                child: const Text('JK', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800)),
              ),
              if (lebar) ...[
                const SizedBox(width: 12),
                const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('JasKita', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 16)),
                  Text('Kasir & admin', style: TextStyle(color: Color(0xFF94A3B8), fontSize: 12)),
                ]),
              ],
            ]),
            const SizedBox(height: 28),
            for (final (i, n) in navItems.indexed)
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Pressable(
                  onTap: () => context.go(n.path),
                  semanticLabel: n.label,
                  child: Container(
                    height: 48,
                    padding: EdgeInsets.symmetric(horizontal: lebar ? 14 : 0),
                    decoration: BoxDecoration(
                      color: i == idx ? const Color(0xFF1E293B) : Colors.transparent,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(mainAxisAlignment: lebar ? MainAxisAlignment.start : MainAxisAlignment.center, children: [
                      Badge(
                        isLabelVisible: !lebar && n.path == '/transaksi' && aktif > 0,
                        label: Text('$aktif'),
                        child: Icon(n.icon, size: 22, color: i == idx ? Colors.white : const Color(0xFF94A3B8)),
                      ),
                      if (lebar) ...[
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(n.label,
                              style: TextStyle(
                                  color: i == idx ? Colors.white : const Color(0xFFCBD5E1),
                                  fontWeight: FontWeight.w600,
                                  fontSize: 14)),
                        ),
                        if (n.path == '/transaksi' && aktif > 0)
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                            decoration: BoxDecoration(color: JK.amber, borderRadius: BorderRadius.circular(99)),
                            child: Text('$aktif',
                                style: const TextStyle(color: JK.sidebar, fontSize: 12, fontWeight: FontWeight.w800)),
                          ),
                      ],
                    ]),
                  ),
                ),
              ),
            const Spacer(),
            if (lebar && session.nama != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(session.nama!,
                    style: const TextStyle(color: Color(0xFFCBD5E1), fontSize: 13, fontWeight: FontWeight.w600)),
              ),
            Pressable(
              semanticLabel: 'Keluar',
              onTap: () async {
                if (await konfirmasi(context,
                    judul: 'Keluar dari JasKita?', isi: 'Anda perlu masuk lagi dengan email dan password.', aksi: 'Keluar')) {
                  ref.read(sessionProvider.notifier).logout();
                }
              },
              child: SizedBox(
                height: 44,
                child: Row(mainAxisAlignment: lebar ? MainAxisAlignment.start : MainAxisAlignment.center, children: [
                  SizedBox(width: lebar ? 14 : 0),
                  const Icon(Icons.logout_rounded, size: 20, color: Color(0xFF94A3B8)),
                  if (lebar) ...[
                    const SizedBox(width: 12),
                    const Text('Keluar', style: TextStyle(color: Color(0xFF94A3B8), fontWeight: FontWeight.w600)),
                  ],
                ]),
              ),
            ),
          ]),
        ),
      ),
    );
  }
}

/// Kepala halaman: judul + tanggal di kiri, aksi di kanan.
class PageHeader extends StatelessWidget {
  const PageHeader({super.key, required this.title, this.subtitle, this.trailing});
  final String title;
  final String? subtitle;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final hp = isHp(context);
    return Padding(
      padding: EdgeInsets.fromLTRB(hp ? 16 : 28, hp ? 12 : 24, hp ? 16 : 28, hp ? 12 : 16),
      child: Row(children: [
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, style: TextStyle(fontSize: hp ? 22 : 26, fontWeight: FontWeight.w800, letterSpacing: -0.4)),
            if (subtitle != null) ...[const SizedBox(height: 2), Muted(subtitle!, size: 13)],
          ]),
        ),
        ?trailing,
      ]),
    );
  }
}
