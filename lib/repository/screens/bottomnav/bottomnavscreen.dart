import 'package:ecommerc_ui_kit/controller/aisettings_controller.dart';
import 'package:ecommerc_ui_kit/controller/cart_controller.dart';
import 'package:ecommerc_ui_kit/controller/bottom_nav_controller.dart';
import 'package:ecommerc_ui_kit/repository/widgets/ai_mic_button.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:get/get.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

class BottomNavScreen extends StatelessWidget {
  final int? initialIndex;
  const BottomNavScreen({super.key, this.initialIndex});

  static const _tabColorActive = Colors.black87;
  static const _tabColorInactive = Colors.black54;

  @override
  Widget build(BuildContext context) {
    final bottomC = Get.isRegistered<BottomNavController>()
        ? Get.find<BottomNavController>()
        : Get.put(BottomNavController(initialIndex: initialIndex));

    final cartC = Get.find<CartController>();
    final ai = Get.find<AiSettings>();

    return Obx(
      () => Scaffold(
        body: bottomC.currentPage,

        // 👇 FAB: AI mic when aiEnabled==true, otherwise your old QR button
        floatingActionButton: Obx(() {
          return ai.aiEnabled.value
              ? const AiMicButton() // shows mic, uses VoiceAssistantController
              : FloatingActionButton(
                  onPressed: bottomC.openCenter,
                  backgroundColor: _tabColorActive,
                  elevation: 4,
                  child: _SvgIcon(
                    'assets/images/QR Alt.svg',
                    size: 22.w,
                    color: Colors.white,
                  ),
                );
        }),
        floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,

        bottomNavigationBar: BottomAppBar(
          shape: const CircularNotchedRectangle(),
          notchMargin: 6.w,
          elevation: 12,
          color: Colors.white,
          child: SizedBox(
            height: 60.h,
            child: Row(
              children: [
                _tab(
                  label: "Home",
                  selected: bottomC.currentIndex.value == 0,
                  iconBuilder: (color) => _SvgIcon(
                    'assets/images/Home.svg',
                    size: 24.w,
                    color: color,
                  ),
                  onTap: () => bottomC.changeTab(0),
                ),
                Obx(() {
                  final count = cartC.count.value;
                  return _tab(
                    label: "Cart",
                    selected: bottomC.currentIndex.value == 1,
                    iconBuilder: (color) => _CartIconWithBadge(
                      color: color,
                      count: count,
                      iconSize: 24.w,
                    ),
                    onTap: () => bottomC.changeTab(1),
                  );
                }),
                const Spacer(),
                _tab(
                  label: "Category",
                  selected: bottomC.currentIndex.value == 2,
                  iconBuilder: (color) => _SvgIcon(
                    'assets/images/category.svg',
                    size: 24.w,
                    color: color,
                  ),
                  onTap: () => bottomC.changeTab(2),
                ),
                _tab(
                  label: "Profile",
                  selected: bottomC.currentIndex.value == 3,
                  iconBuilder: (color) => _SvgIcon(
                    'assets/images/profile.svg',
                    size: 24.w,
                    color: color,
                  ),
                  onTap: () => bottomC.changeTab(3),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ... (baqi helper widgets same rakho)

  Widget _tab({
    required String label,
    required bool selected,
    required Widget Function(Color color) iconBuilder,
    required VoidCallback onTap,
  }) {
    final color = selected ? _tabColorActive : _tabColorInactive;
    return Expanded(
      child: InkWell(
        onTap: onTap,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(height: 6.h), // was 8
            iconBuilder(color),
            SizedBox(height: 3.h), // was 4
            Text(
              label,
              style: TextStyle(
                color: color,
                fontSize: 11.sp, // was 12 static
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                height: 1.2,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SvgIcon extends StatelessWidget {
  final String asset;
  final double size;
  final Color? color;
  const _SvgIcon(this.asset, {this.size = 20, this.color, super.key});

  @override
  Widget build(BuildContext context) {
    return SvgPicture.asset(
      asset,
      width: size,
      height: size,
      colorFilter: color != null
          ? ColorFilter.mode(color!, BlendMode.srcIn)
          : null,
    );
  }
}

class _CartIconWithBadge extends StatelessWidget {
  final Color color;
  final int count;
  final double
  iconSize; // new: we pass size from parent so it's also responsive
  const _CartIconWithBadge({
    required this.color,
    required this.count,
    required this.iconSize,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final showBadge = count > 0;
    final textCount = count > 99 ? "99+" : count.toString();

    return Stack(
      clipBehavior: Clip.none,
      children: [
        _SvgIcon('assets/images/Cart.svg', size: iconSize, color: color),

        if (showBadge)
          Positioned(
            right: -4.w, // was -4
            top: -4.h,
            child: Container(
              padding: EdgeInsets.symmetric(
                horizontal: 4.w, // was 5
                vertical: 2.h, // same but responsive
              ),
              decoration: BoxDecoration(
                color: Colors.redAccent,
                borderRadius: BorderRadius.circular(8.r), // was 10
                boxShadow: [
                  BoxShadow(
                    color: Colors.redAccent.withOpacity(0.4),
                    blurRadius: 4.r,
                    offset: Offset(0, 2.h),
                  ),
                ],
              ),
              constraints: BoxConstraints(
                minWidth: 16.w, // was 18
                minHeight: 14.h, // was 16
              ),
              child: Center(
                child: Text(
                  textCount,
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 9.sp, // was 10
                    fontWeight: FontWeight.w700,
                    height: 1.1,
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
