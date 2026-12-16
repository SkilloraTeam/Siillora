import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/motion/motion.dart';
import '../../core/navigation/shell_bus.dart';
import '../../core/widgets/app_bottom_nav.dart';
import '../account/account_page.dart';
import '../account/account_store.dart';
import '../catalog/category_page.dart';
import '../chat/chat_list_page.dart';
import '../home/home_page.dart';
import '../notifications/notification_repository.dart';
import '../orders/orders_page.dart';
import '../payments/payments_page.dart';

/// Kerangka utama setelah login: 5 tab + bottom navigation.
class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  static const _items = [
    NavItem('Beranda', Icons.home_outlined, Icons.home_rounded),
    NavItem('Kategori', Icons.grid_view_outlined, Icons.grid_view_rounded),
    NavItem('Bayar', Icons.payments_outlined, Icons.payments_rounded),
    NavItem(
      'Chat',
      Icons.chat_bubble_outline_rounded,
      Icons.chat_bubble_rounded,
    ),
    NavItem('Akun', Icons.person_outline_rounded, Icons.person_rounded),
  ];

  final _categoryNav = GlobalKey<NavigatorState>();
  final _chatNav = GlobalKey<NavigatorState>();

  // Pemicu untuk memperbarui daftar percakapan.
  final ValueNotifier<int> _chatRefreshTrigger = ValueNotifier<int>(0);

  int _index = 0;

  bool _hasUnreadNotifications = false;
  RealtimeChannel? _notificationChannel;

  @override
  void initState() {
    super.initState();

    AccountStore.instance.loadCurrentAccount();

    _loadUnreadNotifications();
    _subscribeToNotifications();

    ShellBus.openOrders.addListener(_showOrders);
    ShellBus.openHome.addListener(_showHome);
  }

  @override
  void dispose() {
    ShellBus.openOrders.removeListener(_showOrders);
    ShellBus.openHome.removeListener(_showHome);

    _chatRefreshTrigger.dispose();

    final channel = _notificationChannel;
    if (channel != null) {
      unawaited(
        NotificationRepository.instance.unsubscribe(channel),
      );
    }

    super.dispose();
  }

  /// Mengambil jumlah notifikasi yang belum dibaca.
  Future<void> _loadUnreadNotifications() async {
    try {
      final count =
          await NotificationRepository.instance.fetchUnreadCount();

      if (!mounted) return;

      setState(() {
        _hasUnreadNotifications = count > 0;
      });
    } catch (error) {
      debugPrint('Gagal memuat jumlah notifikasi: $error');
    }
  }

  /// Mendengarkan notifikasi baru melalui Supabase Realtime.
  void _subscribeToNotifications() {
    try {
      _notificationChannel =
          NotificationRepository.instance.subscribeToNotifications(
        onInsert: (_) {
          _loadUnreadNotifications();
        },
      );
    } catch (error) {
      debugPrint('Gagal berlangganan notifikasi: $error');
    }
  }

  /// Membuka daftar pesanan pada tab Kategori.
  void _showOrders() {
    setState(() => _index = 1);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      final nav = _categoryNav.currentState;
      if (nav == null) return;

      nav.popUntil((route) => route.isFirst);
      nav.push(
        appRoute<void>(const OrdersPage()),
      );
    });
  }

  /// Kembali ke tab Beranda.
  void _showHome() {
    setState(() => _index = 0);
  }

  /// Navigator terpisah untuk tab Kategori dan Chat.
  Widget _nested(
    int tab,
    GlobalKey<NavigatorState> key,
    Widget Function() root,
  ) {
    return NavigatorPopHandler<Object?>(
      enabled: _index == tab,
      onPopWithResult: (_) {
        final nav = key.currentState;

        if (nav != null && nav.canPop()) {
          nav.pop();
        } else {
          _go(0);
        }
      },
      child: Navigator(
        key: key,
        onGenerateRoute: (_) => appRoute<void>(root()),
      ),
    );
  }

  /// Tampilan Beranda berdasarkan status pemuatan profil.
  Widget _buildHome() {
    return ListenableBuilder(
      listenable: AccountStore.instance,
      builder: (context, _) {
        final store = AccountStore.instance;
        final account = store.active;

        if (store.loading) {
          return const Center(
            child: CircularProgressIndicator(),
          );
        }

        if (account == null) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.person_off_outlined,
                    size: 48,
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Profil pengguna belum tersedia.',
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 8),
                  if (store.error != null)
                    Text(
                      store.error!,
                      textAlign: TextAlign.center,
                    ),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: () {
                      store.loadCurrentAccount();
                    },
                    child: const Text('Coba lagi'),
                  ),
                ],
              ),
            ),
          );
        }

        return HomePage(
          userName: account.firstName,
          onOpenProfile: () => _go(4),
          onOpenCategories: () => _go(1),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final keyboardOpen =
        MediaQuery.viewInsetsOf(context).bottom > 0;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        body: IndexedStack(
          index: _index,
          children: [
            _buildHome(),
            _nested(
              1,
              _categoryNav,
              () => CategoryPage(
                onBack: () => _go(0),
              ),
            ),
            PaymentsPage(
              onBack: () => _go(0),
            ),
            _nested(
              3,
              _chatNav,
              () => ChatListPage(
                onBack: () => _go(0),
                refreshTrigger: _chatRefreshTrigger,
              ),
            ),
            AccountPage(
              onBack: () => _go(0),
            ),
          ],
        ),
        bottomNavigationBar: keyboardOpen
            ? null
            : AppBottomNav(
                items: _items,
                currentIndex: _index,
                onChanged: _go,
                showAccountNotification: _hasUnreadNotifications,
              ),
      ),
    );
  }

  /// Mengubah tab aktif.
  void _go(int index) {
    if (index == _index) return;

    setState(() {
      _index = index;
    });

    // Refresh daftar chat setiap kali tab Chat dibuka.
    if (index == 3) {
      _chatRefreshTrigger.value++;
    }

    // Perbarui indikator notifikasi saat membuka tab Akun.
    if (index == 4) {
      _loadUnreadNotifications();
    }
  }
}