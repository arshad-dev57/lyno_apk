import 'package:ecommerc_ui_kit/controller/aisettings_controller.dart';
import 'package:ecommerc_ui_kit/controller/profile_controller.dart';
import 'package:ecommerc_ui_kit/models/profile_model.dart';
import 'package:ecommerc_ui_kit/repository/screens/login/loginscreen.dart';
import 'package:ecommerc_ui_kit/repository/screens/myorders_screen.dart';
import 'package:ecommerc_ui_kit/repository/screens/profile_details_screen.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class AccountPage extends StatelessWidget {
  const AccountPage({super.key, this.onBack});
  final VoidCallback? onBack;

  String _initialsFromName(String name) {
    final parts = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((s) => s.isNotEmpty)
        .toList();
    if (parts.isEmpty) return 'AN';
    if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
    return (parts.first.substring(0, 1) + parts.last.substring(0, 1))
        .toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final c = Get.put(ProfileController());
    final AiSettings aiSettings = Get.find<AiSettings>();

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Obx(() {
          if (c.isLoading.value &&
              c.profile.value == null &&
              !c.isUnauthorized.value &&
              c.error.isEmpty) {
            return const Center(child: CircularProgressIndicator());
          }

          if (c.isUnauthorized.value) {
            return _CenterAuthPrompt(
              onLogin: () => Get.to(() => const LoginScreen()),
              onRetry: () => c.fetchProfile(context),
            );
          }

          final hasError = c.error.isNotEmpty;
          final ProfileModel? p = c.profile.value;
          final initials = _initialsFromName(p?.name ?? 'AN');

          return CustomScrollView(
            physics: const BouncingScrollPhysics(),
            slivers: [
              SliverToBoxAdapter(child: _Header(onBack: onBack)),

              if (hasError)
                SliverToBoxAdapter(
                  child: Container(
                    margin: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFF3F0),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.error_outline, color: Colors.red),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            c.error.value,
                            style: const TextStyle(color: Colors.red),
                          ),
                        ),
                        TextButton(
                          onPressed: () => c.fetchProfile(context),
                          child: const Text('Retry'),
                        ),
                      ],
                    ),
                  ),
                ),

              SliverToBoxAdapter(
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    const _Banner(),
                    Positioned.fill(
                      top: 72,
                      child: Align(
                        alignment: Alignment.bottomCenter,
                        child: Container(
                          height: 56,
                          width: 56,
                          decoration: BoxDecoration(
                            color: const Color(0xFF2E2E2E),
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white, width: 2),
                            boxShadow: const [
                              BoxShadow(
                                color: Color(0x22000000),
                                blurRadius: 6,
                                offset: Offset(0, 2),
                              ),
                            ],
                          ),
                          child: Center(
                            child: Text(
                              initials,
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w800,
                                fontSize: 18,
                                letterSpacing: 1,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              const SliverToBoxAdapter(child: SizedBox(height: 36)),

              // --- My Orders Section ---
              SliverToBoxAdapter(
                child: _Section(
                  items: [
                    _RowSpec(
                      'My orders',
                      Icons.work_outline,
                      onTap: () => Get.to(
                        () => const MyOrdersPage(),
                        transition: Transition.leftToRight,
                        duration: const Duration(milliseconds: 600),
                        curve: Curves.easeOutCubic,
                      ),
                    ),
                    const _RowSpec('Need help?', Icons.help_outline),
                    const _RowSpec(
                      'Gift cards & vouchers',
                      Icons.card_giftcard,
                    ),
                  ],
                ),
              ),

              const _SpacerSliver(),

              // --- My Details Section ---
              SliverToBoxAdapter(
                child: _Section(
                  items: [
                    _RowSpec(
                      'My details',
                      Icons.badge_outlined,
                      onTap: () => Get.to(
                        () => const MyDetailsPage(),
                        arguments: p,
                        transition: Transition.leftToRight,
                        duration: const Duration(milliseconds: 600),
                        curve: Curves.easeOutCubic,
                      ),
                    ),
                    const _RowSpec('Address book', Icons.home_outlined),
                    const _RowSpec('Payment methods', Icons.credit_card),
                    const _RowSpec(
                      'Contact preferences',
                      Icons.chat_bubble_outline,
                    ),
                    const _RowSpec('Social accounts', Icons.people_outline),
                  ],
                ),
              ),

              const _SpacerSliver(),

              // --- Returns Section ---
              SliverToBoxAdapter(
                child: _Section(
                  items: const [
                    _RowSpec(
                      'I need a new returns note',
                      Icons.insert_drive_file_outlined,
                    ),
                  ],
                ),
              ),

              const _SpacerSliver(),

              // --- Logout ---
              SliverToBoxAdapter(
                child: InkWell(
                  onTap: () async {
                    c.logout(context);
                  },
                  child: const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                    child: Row(
                      children: [
                        Icon(
                          Icons.turn_left,
                          size: 22,
                          color: Color(0xFF1A1A1A),
                        ),
                        SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            'Sign out',
                            style: TextStyle(
                              fontSize: 15,
                              color: Color(0xFF1A1A1A),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),

              const SliverToBoxAdapter(child: SizedBox(height: 16)),

              // --- AI Assistant Toggle ---
              SliverToBoxAdapter(
                child: GetX<AiSettings>(
                  builder: (a) => Container(
                    margin: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      boxShadow: const [
                        BoxShadow(color: Color(0x11000000), blurRadius: 8),
                      ],
                    ),
                    child: SwitchListTile.adaptive(
                      contentPadding: EdgeInsets.zero,
                      value: a.aiEnabled.value,
                      onChanged: (_) => a.toggle(),
                      title: const Text(
                        "AI Assistant (Agentic Mode)",
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                      subtitle: const Text(
                        "Voice commands, smart search & cart actions",
                      ),
                      activeColor: Colors.black87,
                    ),
                  ),
                ),
              ),
            ],
          );
        }),
      ),
    );
  }
}

/* -------------------- Pieces -------------------- */

class _Header extends StatelessWidget {
  const _Header({this.onBack});
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 48,
      child: Row(
        children: [
          InkWell(
            onTap: onBack ?? () => Navigator.maybePop(context),
            child: const Padding(
              padding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              child: Icon(
                Icons.chevron_left,
                size: 24,
                color: Color(0xFF1A1A1A),
              ),
            ),
          ),
          const Expanded(
            child: Center(
              child: Text(
                'MY ACCOUNT',
                style: TextStyle(
                  fontSize: 14,
                  color: Color(0xFF1A1A1A),
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.6,
                ),
              ),
            ),
          ),
          const SizedBox(width: 24),
        ],
      ),
    );
  }
}

class _Banner extends StatelessWidget {
  const _Banner();
  @override
  Widget build(BuildContext context) =>
      Container(height: 110, color: Colors.black);
}

class _RowSpec {
  final String label;
  final IconData icon;
  final VoidCallback? onTap;
  const _RowSpec(this.label, this.icon, {this.onTap});
}

class _Section extends StatelessWidget {
  const _Section({required this.items});
  final List<_RowSpec> items;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: List.generate(items.length, (i) {
        final item = items[i];
        final isLast = i == items.length - 1;
        return Column(
          children: [
            InkWell(
              onTap: item.onTap,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 14,
                ),
                child: Row(
                  children: [
                    Icon(item.icon, size: 22, color: const Color(0xFF1A1A1A)),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        item.label,
                        style: const TextStyle(
                          fontSize: 15,
                          color: Color(0xFF1A1A1A),
                        ),
                      ),
                    ),
                    const Icon(
                      Icons.chevron_right,
                      size: 18,
                      color: Color(0xFF9B9B9B),
                    ),
                  ],
                ),
              ),
            ),
            if (!isLast)
              const Divider(
                height: 1,
                thickness: 0.6,
                color: Color(0xFFEDEDED),
                indent: 52,
              ),
          ],
        );
      }),
    );
  }
}

class _SpacerSliver extends StatelessWidget {
  const _SpacerSliver();
  @override
  Widget build(BuildContext context) {
    return const SliverToBoxAdapter(
      child: SizedBox(height: 12, child: ColoredBox(color: Color(0xFFF6F6F6))),
    );
  }
}

/* ---------- Center 401 Prompt ---------- */

class _CenterAuthPrompt extends StatelessWidget {
  const _CenterAuthPrompt({required this.onLogin, required this.onRetry});
  final VoidCallback onLogin;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 260),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.lock_outline_rounded,
              size: 56,
              color: Colors.black87,
            ),
            const SizedBox(height: 16),
            const Text(
              "You're not logged in",
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: Colors.black87,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 6),
            const Text(
              "Login to view your cart and checkout.",
              style: TextStyle(
                fontSize: 13,
                color: Colors.black54,
                height: 1.25,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              height: 44,
              child: ElevatedButton.icon(
                onPressed: onLogin,
                icon: const Icon(Icons.login_rounded, size: 18),
                label: const Text(
                  "Go to Login",
                  style: TextStyle(fontWeight: FontWeight.w800),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.black87,
                  foregroundColor: Colors.white,
                  elevation: 3,
                  shadowColor: Colors.black.withOpacity(.25),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 14),
            TextButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh, color: Color(0xFFB23A2B)),
              label: const Text(
                "Retry",
                style: TextStyle(
                  color: Color(0xFFB23A2B),
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
