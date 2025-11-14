import 'package:ecommerc_ui_kit/Extensions/cart_extensions.dart';
import 'package:ecommerc_ui_kit/controller/cart_controller.dart';
import 'package:ecommerc_ui_kit/controller/bottom_nav_controller.dart';
import 'package:ecommerc_ui_kit/controller/recommendation_controller.dart';
import 'package:ecommerc_ui_kit/repository/screens/bottomnav/bottomnavscreen.dart';
import 'package:ecommerc_ui_kit/repository/screens/checkout_screen.dart';
import 'package:ecommerc_ui_kit/repository/screens/favorites_screen.dart';
import 'package:ecommerc_ui_kit/repository/screens/login/loginscreen.dart';
import 'package:ecommerc_ui_kit/repository/screens/product_detail.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

class CartScreen extends StatefulWidget {
  const CartScreen({super.key});

  @override
  State<CartScreen> createState() => _CartScreenState();
}

class _CartScreenState extends State<CartScreen> {
  final CartController cartController = Get.find<CartController>();
  final RecommendationsController recoC = Get.put(RecommendationsController());

  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (cartController.cart.value == null ||
          cartController.cart.value!.items.isEmpty) {
        await cartController.fetchCart(context);
        await cartController.fetchCount();
      } else {
        // debug
        // print('Skipping fetchCart(), using in-memory cart');
      }
      // fetch recos after cart is available
      await recoC.fetchForCart();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF7F7F7),
      appBar: AppBar(
        elevation: 0,
        backgroundColor: Colors.white,
        title: Obx(() {
          final n = cartController.count.value;
          return Text(
            "MY BAG  [$n item${n == 1 ? '' : 's'}]",
            style: TextStyle(
              color: Colors.black,
              fontWeight: FontWeight.w800,
              fontSize: 15.sp,
              height: 1.2,
            ),
          );
        }),
        actions: [
          InkWell(
            onTap: () {
              Get.to(() => FavoritesScreen());
            },
            child: Padding(
              padding: EdgeInsets.only(right: 12.w),
              child: Icon(
                Icons.favorite_border,
                color: Colors.black87,
                size: 20.sp,
              ),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: Obx(() {
          final c = cartController;

          // 0) first load
          if (!c.hasFetchedOnce.value) {
            return const Center(child: CircularProgressIndicator());
          }

          // 1) Unauthorized
          if (c.isUnauthorized.value) {
            return _UnauthorizedView(
              onLogin: () => Get.to(() => const LoginScreen()),
              onRetry: () => c.fetchCart(context),
            );
          }

          // 2) API error other than 401
          if (c.error.isNotEmpty) {
            return _ErrorView(
              message: c.error.value,
              onRetry: () => c.fetchCart(context),
            );
          }

          // 3) normal cart data
          final cart = c.cart.value;
          final items = cart?.items ?? [];

          // empty cart after successful fetch
          if (items.isEmpty) {
            return _EmptyCartView(
              onShop: () {
                if (Get.isRegistered<BottomNavController>()) {
                  final bottomC = Get.find<BottomNavController>();
                  bottomC.changeTab(0);
                  Get.to(() => const BottomNavScreen());
                } else {
                  Get.to(() => const BottomNavScreen(initialIndex: 0));
                }
              },
              onLogin: () => Get.to(() => const LoginScreen()),
            );
          }

          return Stack(
            children: [
              RefreshIndicator(
                onRefresh: () async {
                  await c.fetchCart(context);
                  await c.fetchCount();
                  await recoC.fetchForCart(); // refresh recos too
                },
                child: CustomScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  slivers: [
                    // banner
                    SliverToBoxAdapter(
                      child: Container(
                        margin: EdgeInsets.fromLTRB(12.w, 8.h, 12.w, 12.h),
                        padding: EdgeInsets.all(12.w),
                        decoration: BoxDecoration(
                          color: const Color(0xFFE6F0FB),
                          borderRadius: BorderRadius.circular(8.r),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(
                              Icons.info_outline,
                              size: 16.sp,
                              color: Colors.black87,
                            ),
                            SizedBox(width: 8.w),
                            Expanded(
                              child: Text(
                                "Can we tempt you? Spend a bit more to qualify for FREE Standard Delivery.",
                                style: TextStyle(
                                  fontSize: 12.sp,
                                  height: 1.35,
                                  color: Colors.black87,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),

                    // cart list
                    SliverPadding(
                      padding: EdgeInsets.symmetric(horizontal: 12.w),
                      sliver: SliverList.separated(
                        itemCount: items.length,
                        separatorBuilder: (_, __) => SizedBox(height: 12.h),
                        itemBuilder: (_, i) {
                          final it = items[i];
                          final lineTotal = (it.price * it.quantity)
                              .toStringAsFixed(2);
                          final disable = c.isLoading.value;
                          return InkWell(
                            onTap: () {
                              final product = it.asProductOrStub();
                              Get.to(
                                () => ProductDetailScreen(product: product),
                              );
                            },
                            child: Container(
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(8.r),
                                boxShadow: [
                                  BoxShadow(
                                    color: const Color(0x14000000),
                                    blurRadius: 8.r,
                                    offset: Offset(0, 4.h),
                                  ),
                                ],
                              ),
                              padding: EdgeInsets.all(10.w),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  // product image
                                  ClipRRect(
                                    borderRadius: BorderRadius.circular(6.r),
                                    child: Image.network(
                                      it.image ?? '',
                                      width: 80.w,
                                      height: 78.h,
                                      fit: BoxFit.contain,
                                      alignment: Alignment.center,
                                      filterQuality: FilterQuality.high,
                                      errorBuilder: (_, __, ___) => Container(
                                        width: 68.w,
                                        height: 78.h,
                                        color: const Color(0xFFEFEFEF),
                                        alignment: Alignment.center,
                                        child: Icon(
                                          Icons.image,
                                          color: Colors.grey,
                                          size: 24.sp,
                                        ),
                                      ),
                                    ),
                                  ),
                                  SizedBox(width: 12.w),

                                  // text info
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          it.name,
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontWeight: FontWeight.w700,
                                            height: 1.25,
                                            fontSize: 13.sp,
                                            color: Colors.black,
                                          ),
                                        ),
                                        SizedBox(height: 6.h),
                                        Text(
                                          "${cart!.currency} ${it.price.toStringAsFixed(2)}",
                                          style: TextStyle(
                                            fontWeight: FontWeight.w800,
                                            fontSize: 15.sp,
                                            color: Colors.black87,
                                            height: 1.2,
                                          ),
                                        ),
                                        SizedBox(height: 4.h),
                                        Text(
                                          "Qty ${it.quantity}",
                                          style: TextStyle(
                                            color: Colors.black54,
                                            fontSize: 11.sp,
                                            height: 1.2,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),

                                  // right side actions
                                  Column(
                                    crossAxisAlignment: CrossAxisAlignment.end,
                                    children: [
                                      IconButton(
                                        padding: EdgeInsets.zero,
                                        constraints: const BoxConstraints(),
                                        onPressed: disable
                                            ? null
                                            : () {
                                                c.removeItem(
                                                  context: context,
                                                  productId: it.id,
                                                );
                                              },
                                        icon: Icon(
                                          Icons.delete_outline,
                                          size: 20.sp,
                                          color: Colors.black87,
                                        ),
                                      ),
                                      SizedBox(height: 6.h),

                                      _QtyPill(
                                        qty: it.quantity,
                                        color: Colors.grey,
                                        onInc: disable
                                            ? () {}
                                            : () {
                                                c.updateItemQty(
                                                  context: context,
                                                  productId: it.id,
                                                  qty: it.quantity + 1,
                                                );
                                              },
                                        onDec: disable
                                            ? () {}
                                            : () {
                                                c.updateItemQty(
                                                  context: context,
                                                  productId: it.id,
                                                  qty: it.quantity - 1,
                                                );
                                              },
                                      ),

                                      SizedBox(height: 8.h),

                                      Text(
                                        "${cart.currency} $lineTotal",
                                        style: TextStyle(
                                          fontWeight: FontWeight.w800,
                                          fontSize: 13.sp,
                                          height: 1.2,
                                          color: Colors.black,
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ),

                    SliverToBoxAdapter(child: SizedBox(height: 8.h)),

                    // NEW: You may also like
                    SliverToBoxAdapter(
                      child: _RecommendationsSection(recoC: recoC),
                    ),

                    SliverToBoxAdapter(child: SizedBox(height: 14.h)),

                    // total row
                    SliverToBoxAdapter(
                      child: Container(
                        margin: EdgeInsets.symmetric(horizontal: 12.w),
                        padding: EdgeInsets.symmetric(
                          horizontal: 12.w,
                          vertical: 12.h,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(8.r),
                        ),
                        child: Row(
                          children: [
                            Text(
                              "TOTAL (excluding delivery)",
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                letterSpacing: .2,
                                fontSize: 13.sp,
                                height: 1.3,
                              ),
                            ),
                            const Spacer(),
                            Obx(
                              () => Text(
                                "${c.currency} ${c.subtotal.toStringAsFixed(2)}",
                                style: TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 14.sp,
                                  height: 1.2,
                                  color: Colors.black,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),

                    SliverToBoxAdapter(child: SizedBox(height: 90.h)),
                  ],
                ),
              ),

              // checkout bar fixed bottom
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: SafeArea(
                  top: false,
                  child: Container(
                    padding: EdgeInsets.fromLTRB(12.w, 10.h, 12.w, 12.h),
                    color: Colors.white,
                    child: SizedBox(
                      height: 46.h,
                      child: Obx(() {
                        final loading = c.isLoading.value;
                        return ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.black87,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(6.r),
                            ),
                            padding: EdgeInsets.symmetric(horizontal: 16.w),
                          ),
                          onPressed: loading
                              ? null
                              : () {
                                  final cartNow = c.cart.value!;
                                  Get.to(() => CheckoutScreen(cart: cartNow));
                                },
                          child: Text(
                            "CHECKOUT   ${c.currency} ${c.total.toStringAsFixed(2)}",
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 14.sp,
                              letterSpacing: .3,
                              color: Colors.white,
                              height: 1.2,
                            ),
                          ),
                        );
                      }),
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

/* ---------- state UIs + qty pill + recommendations ---------- */

class _UnauthorizedView extends StatelessWidget {
  const _UnauthorizedView({required this.onLogin, required this.onRetry});
  final VoidCallback onLogin;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 24.w),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.lock_outline_rounded,
              size: 60.sp,
              color: Colors.black87,
            ),
            SizedBox(height: 16.h),
            Text(
              "You're not logged in",
              style: TextStyle(
                fontSize: 18.sp,
                fontWeight: FontWeight.w800,
                height: 1.25,
              ),
              textAlign: TextAlign.center,
            ),
            SizedBox(height: 8.h),
            Text(
              "Login to view your cart and checkout.",
              style: TextStyle(
                color: Colors.black54,
                fontSize: 13.sp,
                height: 1.3,
              ),
              textAlign: TextAlign.center,
            ),
            SizedBox(height: 20.h),
            SizedBox(
              width: 220.w,
              height: 42.h,
              child: ElevatedButton.icon(
                onPressed: onLogin,
                icon: Icon(
                  Icons.login_rounded,
                  size: 18.sp,
                  color: Colors.white,
                ),
                label: Text(
                  "Go to Login",
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 14.sp,
                    height: 1.2,
                    color: Colors.white,
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.black87,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8.r),
                  ),
                ),
              ),
            ),
            SizedBox(height: 10.h),
            TextButton.icon(
              onPressed: onRetry,
              icon: Icon(Icons.refresh, size: 18.sp),
              label: Text(
                "Retry",
                style: TextStyle(fontSize: 13.sp, fontWeight: FontWeight.w600),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyCartView extends StatelessWidget {
  const _EmptyCartView({required this.onShop, required this.onLogin});
  final VoidCallback onShop;
  final VoidCallback onLogin;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 24.w),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 110.w,
              height: 110.w,
              decoration: BoxDecoration(
                color: const Color(0xFFEFF5EE),
                borderRadius: BorderRadius.circular(60.r),
              ),
              child: Icon(
                Icons.shopping_bag_outlined,
                size: 48.sp,
                color: Colors.black87,
              ),
            ),
            SizedBox(height: 16.h),
            Text(
              "Your cart is empty",
              style: TextStyle(
                fontSize: 18.sp,
                fontWeight: FontWeight.w800,
                height: 1.25,
              ),
              textAlign: TextAlign.center,
            ),
            SizedBox(height: 8.h),
            Text(
              "Add items you love and come back to checkout.",
              style: TextStyle(
                color: Colors.black54,
                fontSize: 13.sp,
                height: 1.3,
              ),
              textAlign: TextAlign.center,
            ),
            SizedBox(height: 20.h),
            SizedBox(
              width: 220.w,
              height: 42.h,
              child: ElevatedButton.icon(
                onPressed: onShop,
                icon: Icon(
                  Icons.store_rounded,
                  size: 18.sp,
                  color: Colors.white,
                ),
                label: Text(
                  "Start Shopping",
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 14.sp,
                    color: Colors.white,
                    height: 1.2,
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.black87,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8.r),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ErrorView extends StatelessWidget {
  const _ErrorView({required this.message, required this.onRetry});
  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 24.w),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.error_outline_rounded,
              size: 60.sp,
              color: Colors.redAccent,
            ),
            SizedBox(height: 16.h),
            Text(
              "Something went wrong",
              style: TextStyle(
                fontSize: 18.sp,
                fontWeight: FontWeight.w800,
                height: 1.25,
              ),
              textAlign: TextAlign.center,
            ),
            SizedBox(height: 8.h),
            Text(
              message,
              style: TextStyle(
                color: Colors.black54,
                fontSize: 13.sp,
                height: 1.3,
              ),
              textAlign: TextAlign.center,
            ),
            SizedBox(height: 20.h),
            SizedBox(
              width: 220.w,
              height: 42.h,
              child: ElevatedButton.icon(
                onPressed: onRetry,
                icon: Icon(
                  Icons.refresh_rounded,
                  size: 18.sp,
                  color: Colors.white,
                ),
                label: Text(
                  "Retry",
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 14.sp,
                    height: 1.2,
                    color: Colors.white,
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.black87,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8.r),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}


class _QtyPill extends StatelessWidget {
  const _QtyPill({
    required this.qty,
    required this.onInc,
    required this.onDec,
    required this.color,
  });

  final int qty;
  final VoidCallback onInc;
  final VoidCallback onDec;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 28.h,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(14.r),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          InkWell(
            onTap: onDec,
            borderRadius: BorderRadius.circular(14.r),
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 6.h),
              child: Icon(Icons.remove, size: 16.sp, color: Colors.white),
            ),
          ),
          Container(
            width: 24.w,
            alignment: Alignment.center,
            child: Text(
              "$qty",
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w800,
                fontSize: 13.sp,
                height: 1.2,
              ),
            ),
          ),
          InkWell(
            onTap: onInc,
            borderRadius: BorderRadius.circular(14.r),
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 6.h),
              child: Icon(Icons.add, size: 16.sp, color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }
}

class _RecommendationsSection extends StatelessWidget {
  const _RecommendationsSection({required this.recoC});
  final RecommendationsController recoC;

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      if (recoC.loading.value) {
        return Padding(
          padding: EdgeInsets.symmetric(vertical: 12.h),
          child: const Center(child: CircularProgressIndicator()),
        );
      }
      if (recoC.error.isNotEmpty || recoC.items.isEmpty) {
        return const SizedBox.shrink();
      }
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: EdgeInsets.fromLTRB(12.w, 4.h, 12.w, 8.h),
            child: Text(
              "You may also like",
              style: TextStyle(
                fontWeight: FontWeight.w800,
                fontSize: 16.sp,
                height: 1.2,
              ),
            ),
          ),
          SizedBox(
            height: 250.h,
            child: ListView.separated(
              padding: EdgeInsets.symmetric(horizontal: 12.w),
              scrollDirection: Axis.horizontal,
              itemCount: recoC.items.length,
              separatorBuilder: (_, __) => SizedBox(width: 10.w),
              itemBuilder: (_, i) {
                final p = recoC.items[i];
                String img = "";
                if ((p.images?.isNotEmpty ?? false)) {
                  final first = p.images!.first;
                  if (first is String) {
                    img = first as String;
                  } else {
                    try {
                      img = (first as dynamic).url?.toString() ?? "";
                    } catch (_) {}
                  }
                }
                final price = p.price?.sale ?? 0;
                final currency = p.price?.currency ?? "\$";
                return InkWell(
                  onTap: () => Get.to(() => ProductDetailScreen(product: p)),
                  child: Container(
                    width: 150.w,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(10.r),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0x14000000),
                          blurRadius: 8.r,
                          offset: Offset(0, 4.h),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.vertical(
                            top: Radius.circular(10.r),
                          ),
                          child: AspectRatio(
                            aspectRatio: 1.2,
                            child: Image.network(
                              img,
                              fit: BoxFit.contain,
                              filterQuality: FilterQuality.high,
                              errorBuilder: (_, __, ___) => Container(
                                color: const Color(0xFFEFEFEF),
                                alignment: Alignment.center,
                                child: const Icon(Icons.image_outlined),
                              ),
                            ),
                          ),
                        ),
                        Padding(
                          padding: EdgeInsets.all(8.w),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                p.title ?? "",
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 12.sp,
                                  height: 1.2,
                                ),
                              ),
                              SizedBox(height: 6.h),
                              Text(
                                "$currency ${price.toStringAsFixed(2)}",
                                style: TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 13.sp,
                                  height: 1.2,
                                ),
                              ),
                              SizedBox(height: 8.h),
                              SizedBox(
                                height: 32.h,
                                width: double.infinity,
                                child: ElevatedButton(
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: Colors.black87,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(6.r),
                                    ),
                                  ),
                                  onPressed: () {
                                    final cartC = Get.find<CartController>();
                                    final pid = p.id ?? p.id ?? "";
                                    if (pid.isNotEmpty) {
                                      cartC.addToCart(
                                        context: context,
                                        productId: pid,
                                        qty: 1,
                                      );
                                    }
                                  },
                                  child: Text(
                                    "Add",
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.w800,
                                      fontSize: 12.sp,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      );
    });
  }
}
