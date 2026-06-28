import 'dart:async';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../localization/app_localizations.dart';
import '../services/auth_service.dart';
import '../widgets/agro_card.dart';
import '../widgets/section_header.dart';
import '../widgets/voice_assistant_widget.dart';
import 'ai_chat_screen.dart';
import 'disease_scan_screen.dart';
import 'login_screen.dart';
import 'market_screen.dart';
import 'schemes_screen.dart';
import 'weather_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  static const route = '/home';

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _index = 0;
  bool _isOffline = false;
  late final StreamSubscription<List<ConnectivityResult>> _connectivitySubscription;

  late final List<Widget> _pages = [
    _HomeDashboard(onTabSelected: (index) => setState(() => _index = index)),
    const AiChatScreen(showAppBar: false),
    const DiseaseScanScreen(showAppBar: false),
    const MarketScreen(showAppBar: false),
    const _ProfilePage(),
  ];

  @override
  void initState() {
    super.initState();
    _checkInitialConnectivity();
    _connectivitySubscription = Connectivity().onConnectivityChanged.listen((results) {
      setState(() {
        _isOffline = results.contains(ConnectivityResult.none);
      });
    });
  }

  Future<void> _checkInitialConnectivity() async {
    final results = await Connectivity().checkConnectivity();
    setState(() {
      _isOffline = results.contains(ConnectivityResult.none);
    });
  }

  @override
  void dispose() {
    _connectivitySubscription.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            if (_isOffline)
              Container(
                width: double.infinity,
                color: Theme.of(context).colorScheme.errorContainer,
                padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 16),
                child: Row(
                  children: [
                    Icon(Icons.wifi_off, color: Theme.of(context).colorScheme.onErrorContainer, size: 20),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Offline Mode Active. Using cached data.',
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: Theme.of(context).colorScheme.onErrorContainer,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            Expanded(child: _pages[_index]),
          ],
        ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (value) => setState(() => _index = value),
        destinations: [
          NavigationDestination(
            icon: const Icon(Icons.home_outlined),
            label: l10n.t('home'),
          ),
          NavigationDestination(
            icon: const Icon(Icons.smart_toy_outlined),
            label: l10n.t('ai'),
          ),
          NavigationDestination(
            icon: const Icon(Icons.center_focus_strong),
            label: l10n.t('scan'),
          ),
          NavigationDestination(
            icon: const Icon(Icons.storefront_outlined),
            label: l10n.t('market'),
          ),
          NavigationDestination(
            icon: const Icon(Icons.person_outline),
            label: l10n.t('profile'),
          ),
        ],
      ),
    );
  }
}

class _HomeDashboard extends StatelessWidget {
  const _HomeDashboard({required this.onTabSelected});

  final ValueChanged<int> onTabSelected;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(
          'Namaste, Farmer',
          style: Theme.of(
            context,
          ).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 6),
        const Text(
          'Plan today with crop intelligence, market updates, and weather guidance.',
        ),
        const SizedBox(height: 18),
        AgroCard(
          child: Row(
            children: [
              Icon(
                Icons.wb_sunny_outlined,
                color: Theme.of(context).colorScheme.primary,
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Text(
                  'Partly cloudy. Good window for field inspection before evening.',
                ),
              ),
              IconButton(
                tooltip: 'Weather',
                onPressed: () =>
                    Navigator.pushNamed(context, WeatherScreen.route),
                icon: const Icon(Icons.chevron_right),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        const SectionHeader(title: 'Quick actions'),
        const SizedBox(height: 10),
        GridView.count(
          crossAxisCount: 2,
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          childAspectRatio: 1.24,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          children: [
            _ActionTile(
              icon: Icons.smart_toy_outlined,
              title: 'Ask AI',
              subtitle: 'Voice or text',
              onTap: () => onTabSelected(1),
              onVoiceTap: () {
                showModalBottomSheet(
                  context: context,
                  isScrollControlled: true,
                  backgroundColor: Colors.transparent,
                  builder: (context) => const VoiceAssistantWidget(),
                );
              },
            ),
            _ActionTile(
              icon: Icons.camera_alt_outlined,
              title: 'Scan crop',
              subtitle: 'Camera/gallery',
              onTap: () => onTabSelected(2),
            ),
            _ActionTile(
              icon: Icons.storefront_outlined,
              title: 'Market',
              subtitle: 'Daily prices',
              onTap: () => onTabSelected(3),
            ),
            _ActionTile(
              icon: Icons.account_balance_outlined,
              title: 'Schemes',
              subtitle: 'Govt support',
              onTap: () => Navigator.pushNamed(context, SchemesScreen.route),
            ),
          ],
        ),
        const SizedBox(height: 18),
        const SectionHeader(title: 'Today focus'),
        const SizedBox(height: 10),
        const AgroCard(
          child: Text(
            'Check lower leaves for spots, keep irrigation moderate, and compare mandi prices before selling.',
          ),
        ),
      ],
    );
  }
}

class _ActionTile extends StatelessWidget {
  const _ActionTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.onVoiceTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final VoidCallback? onVoiceTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return AgroCard(
      onTap: onTap,
      child: Stack(
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, size: 30, color: scheme.primary),
              const Spacer(),
              Text(title, style: Theme.of(context).textTheme.titleMedium),
              Text(subtitle, style: Theme.of(context).textTheme.bodySmall),
            ],
          ),
          if (onVoiceTap != null)
            Positioned(
              top: 0,
              right: 0,
              child: IconButton(
                icon: const Icon(Icons.mic, size: 20),
                onPressed: onVoiceTap,
                tooltip: 'Voice Assistant',
                constraints: const BoxConstraints(),
                padding: const EdgeInsets.all(6),
                style: IconButton.styleFrom(
                  backgroundColor: scheme.primaryContainer,
                  foregroundColor: scheme.onPrimaryContainer,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _ProfilePage extends StatelessWidget {
  const _ProfilePage();

  @override
  Widget build(BuildContext context) {
    final auth = context.read<AuthService>();
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text('Profile', style: Theme.of(context).textTheme.headlineSmall),
        const SizedBox(height: 12),
        AgroCard(
          child: ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const CircleAvatar(child: Icon(Icons.person)),
            title: const Text('AgroVision farmer'),
            subtitle: Text(auth.currentUserEmail ?? 'Offline user'),
          ),
        ),
        const SizedBox(height: 12),
        ListTile(
          leading: const Icon(Icons.cloud_outlined),
          title: const Text('Weather advisory'),
          onTap: () => Navigator.pushNamed(context, WeatherScreen.route),
        ),
        ListTile(
          leading: const Icon(Icons.account_balance_outlined),
          title: const Text('Government schemes'),
          onTap: () => Navigator.pushNamed(context, SchemesScreen.route),
        ),
        ListTile(
          leading: const Icon(Icons.logout),
          title: const Text('Logout'),
          onTap: () async {
            await auth.logout();
            if (context.mounted) {
              Navigator.pushNamedAndRemoveUntil(
                context,
                LoginScreen.route,
                (_) => false,
              );
            }
          },
        ),
      ],
    );
  }
}
