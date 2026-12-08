import 'package:flutter/material.dart';

import '../app.dart';
import '../screens/canapena_profile_screen.dart';
import '../screens/home_shell.dart';
import '../screens/login_screen.dart';
import 'campaign.dart';
import 'campaign_detail_screen.dart';
import 'community_screen.dart';
import 'donation_screen.dart';
import 'home_feed_screen.dart';
import 'kitabisa_style.dart';
import 'manage_content_screen.dart';
import 'member_account_screen.dart';

/// Kerangka situs publik: pengunjung & anggota biasa memakai tampilan
/// kampanye, sedangkan ratu/admin mendapat tab Kelola tambahan.
class PublicShell extends StatefulWidget {
  const PublicShell({super.key, this.initialTab = 0});

  final int initialTab;

  @override
  State<PublicShell> createState() => _PublicShellState();
}

class _PublicShellState extends State<PublicShell> {
  late int _index = widget.initialTab;

  bool get _isEditor {
    final role = AppScope.of(context).user?.role;
    return role == 'ratu' || role == 'admin';
  }

  void _select(int index) {
    if (_index == index) return;
    setState(() => _index = index);
  }

  void _openCampaign(CampaignView campaign) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => CampaignDetailScreen(campaign: campaign)),
    );
  }

  Future<void> _openLogin() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const LoginScreen()),
    );
  }

  /// Halaman Sedekah tidak lagi menjadi tab; dibuka dari tombol donasi.
  void _openDonation() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const PublicDonationScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final user = state.user;
    final editor = _isEditor;

    final pages = <Widget>[
      HomeFeedScreen(
        showHero: true,
        onSelectTab: _select,
        onDonate: _openDonation,
        onOpenCampaign: _openCampaign,
      ),
      HomeFeedScreen(
        showHero: false,
        onSelectTab: _select,
        onDonate: _openDonation,
        onOpenCampaign: _openCampaign,
      ),
      const PublicCommunityScreen(),
      MemberAccountScreen(
        onSelectTab: _select,
        onOpenManage: () => _select(editor ? 4 : 3),
      ),
      if (editor) const ManageContentScreen(),
    ];
    final safeIndex = _index >= pages.length ? 0 : _index;

    return Theme(
      data: kitabisaTheme(),
      child: Scaffold(
      appBar: _PublicAppBar(
        signedIn: user != null,
        name: user?.displayName ?? '',
        roleLabel: user?.roleLabel ?? '',
        onHome: () => _select(0),
        onPrograms: () => _select(1),
        onCommunity: () => _select(2),
        onAccount: () => _select(3),
        onLogin: _openLogin,
        onWorkspace: () => Navigator.of(context).push(
          MaterialPageRoute<void>(builder: (_) => const HomeShell()),
        ),
        onProfile: () => Navigator.of(context).push(
          MaterialPageRoute<void>(builder: (_) => const CanapenaProfileScreen()),
        ),
      ),
      body: IndexedStack(index: safeIndex, children: pages),
      bottomNavigationBar: MediaQuery.sizeOf(context).width >= 900
          ? null
          : NavigationBar(
              selectedIndex: safeIndex,
              onDestinationSelected: _select,
              destinations: [
                const NavigationDestination(
                  icon: Icon(Icons.home_outlined),
                  selectedIcon: Icon(Icons.home),
                  label: 'Beranda',
                ),
                const NavigationDestination(
                  icon: Icon(Icons.campaign_outlined),
                  selectedIcon: Icon(Icons.campaign),
                  label: 'Program',
                ),
                const NavigationDestination(
                  icon: Icon(Icons.groups_outlined),
                  selectedIcon: Icon(Icons.groups),
                  label: 'Komunitas',
                ),
                NavigationDestination(
                  icon: const Icon(Icons.person_outline),
                  selectedIcon: const Icon(Icons.person),
                  label: user == null ? 'Masuk' : 'Akun',
                ),
                if (editor)
                  const NavigationDestination(
                    icon: Icon(Icons.edit_note_outlined),
                    selectedIcon: Icon(Icons.edit_note),
                    label: 'Kelola',
                  ),
              ],
            ),
      ),
    );
  }
}

class _PublicAppBar extends StatelessWidget implements PreferredSizeWidget {
  const _PublicAppBar({
    required this.signedIn,
    required this.name,
    required this.roleLabel,
    required this.onHome,
    required this.onPrograms,
    required this.onCommunity,
    required this.onAccount,
    required this.onLogin,
    required this.onWorkspace,
    required this.onProfile,
  });

  final bool signedIn;
  final String name;
  final String roleLabel;
  final VoidCallback onHome;
  final VoidCallback onPrograms;
  final VoidCallback onCommunity;
  final VoidCallback onAccount;
  final VoidCallback onLogin;
  final VoidCallback onWorkspace;
  final VoidCallback onProfile;

  @override
  Size get preferredSize => const Size.fromHeight(64);

  @override
  Widget build(BuildContext context) {
    return AppBar(
      toolbarHeight: 64,
      titleSpacing: 20,
      title: InkWell(
        onTap: onHome,
        borderRadius: BorderRadius.circular(8),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: kBlue,
                borderRadius: BorderRadius.circular(9),
              ),
              child: const Icon(Icons.hive_rounded, color: Colors.white, size: 19),
            ),
            const SizedBox(width: 9),
            const Text(
              'Canapena',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: kInk),
            ),
          ],
        ),
      ),
      actions: [
        LayoutBuilder(
          builder: (context, constraints) {
            final wide = MediaQuery.sizeOf(context).width >= 760;
            return Row(
              children: [
                if (wide) ...[
                  _NavText(label: 'Beranda', onTap: onHome),
                  _NavText(label: 'Program', onTap: onPrograms),
                  _NavText(label: 'Komunitas', onTap: onCommunity),
                  _NavText(label: 'Tentang Kami', onTap: onProfile),
                  const SizedBox(width: 8),
                ],
                if (signedIn)
                  PopupMenuButton<String>(
                    tooltip: 'Akun saya',
                    onSelected: (value) {
                      switch (value) {
                        case 'account':
                          onAccount();
                        case 'workspace':
                          onWorkspace();
                        case 'logout':
                          AppScope.of(context).logout();
                      }
                    },
                    itemBuilder: (context) => [
                      PopupMenuItem<String>(
                        enabled: false,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              name.isEmpty ? 'Anggota' : name,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                color: kInk,
                                fontSize: 13,
                              ),
                            ),
                            Text(
                              roleLabel,
                              style: const TextStyle(fontSize: 11, color: kMuted),
                            ),
                          ],
                        ),
                      ),
                      const PopupMenuDivider(),
                      const PopupMenuItem<String>(
                        value: 'account',
                        child: Text('Akun saya'),
                      ),
                      const PopupMenuItem<String>(
                        value: 'workspace',
                        child: Text('Ruang kerja'),
                      ),
                      const PopupMenuItem<String>(
                        value: 'logout',
                        child: Text('Keluar'),
                      ),
                    ],
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      child: CircleAvatar(
                        radius: 16,
                        backgroundColor: kBlue.withValues(alpha: 0.12),
                        foregroundColor: kBlue,
                        child: Text(
                          _initials(name),
                          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800),
                        ),
                      ),
                    ),
                  )
                else
                  Padding(
                    padding: const EdgeInsets.only(right: 12),
                    child: FilledButton(
                      onPressed: onLogin,
                      style: FilledButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                      ),
                      child: const Text('Masuk'),
                    ),
                  ),
              ],
            );
          },
        ),
      ],
    );
  }

  static String _initials(String name) {
    final parts = name.trim().split(RegExp(r'\s+')).where((part) => part.isNotEmpty).toList();
    if (parts.isEmpty) return '?';
    if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
    return (parts.first.substring(0, 1) + parts.last.substring(0, 1)).toUpperCase();
  }
}

class _NavText extends StatelessWidget {
  const _NavText({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return TextButton(
      onPressed: onTap,
      style: TextButton.styleFrom(
        foregroundColor: kInk,
        textStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
      ),
      child: Text(label),
    );
  }
}
