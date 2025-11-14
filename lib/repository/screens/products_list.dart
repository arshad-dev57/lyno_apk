import 'package:ecommerc_ui_kit/controller/favorite_controller.dart';
import 'package:ecommerc_ui_kit/controller/product_controller.dart';
import 'package:ecommerc_ui_kit/models/product_model.dart';
import 'package:ecommerc_ui_kit/repository/screens/product_detail.dart';
import 'package:ecommerc_ui_kit/repository/widgets/custom_toast.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:shimmer/shimmer.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

class ProductScreen extends StatefulWidget {
  final String categoryId;
  const ProductScreen({super.key, required this.categoryId});

  @override
  State<ProductScreen> createState() => _ProductScreenState();
}

class _ProductScreenState extends State<ProductScreen> {
  late final ProductController ctrl;

  // --- UI/Filter state (local) ---
  final TextEditingController _search = TextEditingController();
  final RxString query = ''.obs;
  final RxBool inStockOnly = false.obs;
  final RxString sortKey =
      'relevant'.obs; // relevant | price_low | price_high | newest
  final RxDouble minPrice = 0.0.obs;
  final RxDouble maxPrice = 0.0.obs;
  final Rx<RangeValues> priceRange = const RangeValues(0, 0).obs;

  @override
  void initState() {
    super.initState();

    ctrl = Get.put(
      ProductController(categoryId: widget.categoryId),
      tag: widget.categoryId,
    );

    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (ctrl.items.isEmpty && !ctrl.isLoading.value) {
        await ctrl.fetchInitial(context);
      }
      _initPriceRange();
    });

    // whenever items change, re-compute price range if not set
    ever(ctrl.items, (_) => _initPriceRange());
  }

  void _initPriceRange() {
    if (ctrl.items.isEmpty) return;
    final prices = ctrl.items.map((e) => e.price.sale.toDouble()).toList()
      ..sort();
    final lo = prices.first;
    final hi = prices.last;

    if (minPrice.value == 0 && maxPrice.value == 0) {
      // first init
      minPrice.value = lo;
      maxPrice.value = hi;
      priceRange.value = RangeValues(lo, hi);
    } else {
      // clamp existing selection in case data changed
      final clampedStart = priceRange.value.start.clamp(lo, hi).toDouble();
      final clampedEnd = priceRange.value.end.clamp(lo, hi).toDouble();
      priceRange.value = RangeValues(clampedStart, clampedEnd);
    }
  }

  // ---- filtering + sorting on the fly (client side) ----
  List<Product> filteredItems() {
    final q = query.value.trim().toLowerCase();
    final pr = priceRange.value;

    var list = ctrl.items.where((p) {
      final okText =
          q.isEmpty ||
          p.title.toLowerCase().contains(q) ||
          (p.brand ?? '').toLowerCase().contains(q) ||
          p.tags.any((t) => t.toLowerCase().contains(q));

      final price = p.price.sale.toDouble();
      final okPrice = price >= pr.start && price <= pr.end;

      final okStock = !inStockOnly.value || p.inStock;

      return okText && okPrice && okStock;
    }).toList();

    switch (sortKey.value) {
      case 'price_low':
        list.sort((a, b) => a.price.sale.compareTo(b.price.sale));
        break;
      case 'price_high':
        list.sort((a, b) => b.price.sale.compareTo(a.price.sale));
        break;
      case 'newest':
        // add logic if you track createdAt
        break;
      default: // 'relevant'
        break;
    }

    return list;
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const dark = Colors.black87;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          "Products",
          style: TextStyle(
            fontWeight: FontWeight.w700,
            fontSize: 15.sp,
            height: 1.2,
            color: Colors.white,
          ),
        ),
        centerTitle: true,
        backgroundColor: dark,
      ),
      body: Obx(() {
        // 1) FIRST LOAD STATE -> shimmer page
        if (ctrl.isLoading.value && ctrl.items.isEmpty) {
          return const _ProductScreenSkeleton();
        }

        // error state
        if (ctrl.error.isNotEmpty && ctrl.items.isEmpty) {
          return Center(child: Text(ctrl.error.value));
        }

        // empty state
        if (ctrl.items.isEmpty) {
          return const Center(child: Text("No products found."));
        }

        final items = filteredItems();

        return NotificationListener<ScrollNotification>(
          onNotification: (sn) {
            if (sn.metrics.pixels >= sn.metrics.maxScrollExtent - 200) {
              ctrl.fetchMore(context);
            }
            return false;
          },
          child: CustomScrollView(
            slivers: [
              // --- Search bar ---
              SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.fromLTRB(12.w, 12.h, 12.w, 8.h),
                  child: _SearchBar(
                    controller: _search,
                    onChanged: (v) => query.value = v,
                    onClear: () {
                      _search.clear();
                      query.value = '';
                    },
                  ),
                ),
              ),

              // --- filters row ---
              SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.fromLTRB(12.w, 0, 12.w, 10.h),
                  child: Row(
                    children: [
                      ChipButton(
                        icon: Icons.tune_rounded,
                        label: "Filters",
                        onTap: () => _openFilters(context),
                      ),
                      SizedBox(width: 8.w),
                      Obx(
                        () => ChipDropdown(
                          value: sortKey.value,
                          items: const {
                            'relevant': 'Sort: Relevant',
                            'price_low': 'Price: Low → High',
                            'price_high': 'Price: High → Low',
                            'newest': 'Newest',
                          },
                          onChanged: (v) => sortKey.value = v,
                        ),
                      ),
                      const Spacer(),
                      Obx(
                        () => FilterBadge(
                          active:
                              inStockOnly.value ||
                              query.value.isNotEmpty ||
                              priceRange.value.start > minPrice.value ||
                              priceRange.value.end < maxPrice.value ||
                              sortKey.value != 'relevant',
                          onClear: () {
                            inStockOnly.value = false;
                            sortKey.value = 'relevant';
                            query.value = '';
                            _search.clear();
                            priceRange.value = RangeValues(
                              minPrice.value,
                              maxPrice.value,
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              // --- product grid ---
              SliverPadding(
                padding: EdgeInsets.fromLTRB(12.w, 0, 12.w, 12.h),
                sliver: SliverGrid(
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    mainAxisSpacing: 12.h,
                    crossAxisSpacing: 12.w,
                    childAspectRatio: 0.68,
                  ),
                  delegate: SliverChildBuilderDelegate((context, index) {
                    if (index >= items.length) return const SizedBox();
                    final product = items[index];
                    return ProductCard(product: product);
                  }, childCount: items.length),
                ),
              ),

              // --- bottom loading more state ---
              SliverToBoxAdapter(
                child: Obx(
                  () => ctrl.isLoading.value
                      ? Padding(
                          padding: EdgeInsets.symmetric(vertical: 16.h),
                          child: const Center(
                            child: CircularProgressIndicator(),
                          ),
                        )
                      : const SizedBox.shrink(),
                ),
              ),
            ],
          ),
        );
      }),
    );
  }

  void _openFilters(BuildContext context) {
    const dark = Colors.black87;
    Get.bottomSheet(
      Obx(() {
        final pr = priceRange.value;
        return Container(
          padding: EdgeInsets.fromLTRB(16.w, 12.h, 16.w, 24.h),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(18.r)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 30.w,
                height: 4.h,
                decoration: BoxDecoration(
                  color: Colors.black12,
                  borderRadius: BorderRadius.circular(2.r),
                ),
              ),
              SizedBox(height: 12.h),

              Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  "Filters",
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 15.sp, // was 16
                    height: 1.2,
                    color: Colors.black,
                  ),
                ),
              ),
              SizedBox(height: 16.h),

              // In stock
              SwitchListTile.adaptive(
                contentPadding: EdgeInsets.zero,
                title: Text(
                  "In stock only",
                  style: TextStyle(
                    fontSize: 13.sp,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                value: inStockOnly.value,
                activeColor: dark,
                onChanged: (v) => inStockOnly.value = v,
              ),

              SizedBox(height: 8.h),

              // Price Range
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    "Price range",
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 13.sp, // was 14
                      height: 1.2,
                    ),
                  ),
                  Text(
                    "PKR ${pr.start.toStringAsFixed(0)} – ${pr.end.toStringAsFixed(0)}",
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 12.sp,
                      height: 1.2,
                    ),
                  ),
                ],
              ),
              RangeSlider(
                values: pr,
                min: minPrice.value,
                max: maxPrice.value,
                divisions: (maxPrice.value - minPrice.value)
                    .clamp(1, 100)
                    .toInt(),
                onChanged: (v) => priceRange.value = v,
                activeColor: dark,
                labels: RangeLabels(
                  pr.start.toStringAsFixed(0),
                  pr.end.toStringAsFixed(0),
                ),
              ),

              SizedBox(height: 8.h),

              // Buttons
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () {
                        inStockOnly.value = false;
                        sortKey.value = 'relevant';
                        priceRange.value = RangeValues(
                          minPrice.value,
                          maxPrice.value,
                        );
                      },
                      child: Text(
                        "Reset",
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 13.sp,
                        ),
                      ),
                    ),
                  ),
                  SizedBox(width: 12.w),
                  Expanded(
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: dark,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10.r),
                        ),
                      ),
                      onPressed: () => Get.back(),
                      child: Text(
                        "Apply",
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                          fontSize: 13.sp,
                          height: 1.2,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      }),
      isScrollControlled: true,
    );
  }
}

// ===================== UI Pieces =====================

class _SearchBar extends StatelessWidget {
  const _SearchBar({
    required this.controller,
    required this.onChanged,
    required this.onClear,
  });

  final TextEditingController controller;
  final ValueChanged<String> onChanged;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 40.h, // was 44
      decoration: BoxDecoration(
        color: const Color(0xFFF4F5F7),
        borderRadius: BorderRadius.circular(10.r), // was 12
        border: Border.all(color: const Color(0xFFEAECEF), width: 1.w),
      ),
      padding: EdgeInsets.symmetric(horizontal: 10.w),
      child: Row(
        children: [
          Icon(Icons.search_rounded, color: Colors.black54, size: 18.sp),
          SizedBox(width: 6.w),
          Expanded(
            child: TextField(
              controller: controller,
              onChanged: onChanged,
              decoration: InputDecoration(
                hintText: "Search products",
                border: InputBorder.none,
                isCollapsed: true,
                hintStyle: TextStyle(fontSize: 13.sp, color: Colors.black45),
              ),
              style: TextStyle(fontSize: 13.sp, height: 1.3),
            ),
          ),
          if (controller.text.isNotEmpty)
            InkWell(
              onTap: onClear,
              borderRadius: BorderRadius.circular(20.r),
              child: Padding(
                padding: EdgeInsets.all(6.w),
                child: Icon(
                  Icons.close_rounded,
                  size: 16.sp, // was 18
                  color: Colors.black45,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class ChipButton extends StatelessWidget {
  const ChipButton({required this.icon, required this.label, this.onTap});
  final IconData icon;
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(18.r),
      onTap: onTap,
      child: Container(
        height: 32.h, // was 36
        padding: EdgeInsets.symmetric(horizontal: 12.w),
        decoration: BoxDecoration(
          color: const Color(0xFFF4F5F7),
          border: Border.all(color: const Color(0xFFEAECEF), width: 1.w),
          borderRadius: BorderRadius.circular(18.r),
        ),
        child: Row(
          children: [
            Icon(
              icon,
              size: 16.sp, // was 18
              color: Colors.black54,
            ),
            SizedBox(width: 6.w),
            Text(
              label,
              style: TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 12.sp,
                height: 1.2,
                color: Colors.black,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class ChipDropdown extends StatelessWidget {
  const ChipDropdown({
    required this.value,
    required this.items,
    required this.onChanged,
  });

  final String value;
  final Map<String, String> items;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 32.h, // was 36
      padding: EdgeInsets.symmetric(horizontal: 10.w),
      decoration: BoxDecoration(
        color: const Color(0xFFF4F5F7),
        border: Border.all(color: const Color(0xFFEAECEF), width: 1.w),
        borderRadius: BorderRadius.circular(18.r),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: value,
          borderRadius: BorderRadius.circular(12.r),
          style: TextStyle(
            fontSize: 12.sp,
            fontWeight: FontWeight.w700,
            color: Colors.black,
          ),
          iconSize: 16.sp,
          onChanged: (v) {
            if (v != null) onChanged(v);
          },
          items: items.entries
              .map(
                (e) => DropdownMenuItem<String>(
                  value: e.key,
                  child: Text(
                    e.value,
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 12.sp,
                      color: Colors.black,
                      height: 1.2,
                    ),
                  ),
                ),
              )
              .toList(),
        ),
      ),
    );
  }
}

class FilterBadge extends StatelessWidget {
  const FilterBadge({required this.active, required this.onClear, super.key});
  final bool active;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    if (!active) return const SizedBox.shrink();
    return InkWell(
      onTap: onClear,
      borderRadius: BorderRadius.circular(20.r),
      child: Container(
        height: 26.h, // was 28
        padding: EdgeInsets.symmetric(horizontal: 10.w),
        decoration: BoxDecoration(
          color: const Color(0xFFEFF7F0),
          borderRadius: BorderRadius.circular(20.r),
        ),
        child: Row(
          children: [
            Icon(
              Icons.filter_alt_off_rounded,
              size: 14.sp, // was 16
              color: const Color(0xFF2BB24C),
            ),
            SizedBox(width: 4.w),
            Text(
              "Clear",
              style: TextStyle(
                color: const Color(0xFF2BB24C),
                fontWeight: FontWeight.w800,
                fontSize: 11.sp,
                height: 1.2,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class ProductCard extends StatefulWidget {
  final Product product;
  const ProductCard({required this.product, super.key});

  @override
  State<ProductCard> createState() => ProductCardState();
}

class ProductCardState extends State<ProductCard> {
  final FavoriteController favC = Get.put(FavoriteController());
  bool _pressed = false;

  Product get p => widget.product;

  // custom transition (same feel as home screen now)
  Route _buildProductRoute(Product product) {
    return PageRouteBuilder(
      transitionDuration: const Duration(milliseconds: 800),
      reverseTransitionDuration: const Duration(milliseconds: 800),
      pageBuilder: (context, animation, secondaryAnimation) {
        return ProductDetailScreen(product: product);
      },
      transitionsBuilder: (context, animation, secondaryAnimation, child) {
        final curved = CurvedAnimation(
          parent: animation,
          curve: Curves.easeOutCubic,
          reverseCurve: Curves.easeInCubic,
        );

        final scaleTween = Tween<double>(begin: 0.92, end: 1.0);
        final fadeTween = Tween<double>(begin: 0.0, end: 1.0);

        return FadeTransition(
          opacity: fadeTween.animate(curved),
          child: ScaleTransition(
            scale: scaleTween.animate(curved),
            child: child,
          ),
        );
      },
    );
  }

  Future<void> _goToDetail() async {
    // release press scale animation first
    setState(() => _pressed = false);

    // tiny delay so user actually SEES tap feedback
    await Future.delayed(const Duration(milliseconds: 30));

    // push with custom route
    Navigator.of(context).push(_buildProductRoute(p));
  }

  @override
  Widget build(BuildContext context) {
    final sale = p.price.sale.toDouble();
    final mrp = p.price.mrp.toDouble();
    final hasMrp = mrp > sale;

    return AnimatedScale(
      duration: const Duration(milliseconds: 120),
      curve: Curves.easeOutCubic,
      scale: _pressed ? 0.97 : 1.0,
      child: Material(
        elevation: 1,
        borderRadius: BorderRadius.circular(12.r),
        clipBehavior: Clip.antiAlias,
        child: Ink(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12.r),
            color: Colors.white,
          ),
          child: Stack(
            children: [
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTapDown: (_) => setState(() => _pressed = true),
                onTapCancel: () => setState(() => _pressed = false),
                onTapUp: (_) => _goToDetail(),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // IMAGE
                    AspectRatio(
                      aspectRatio: 1,
                      child: Hero(
                        tag: "prod-image-${p.id}",
                        child: Container(
                          color: Colors.white,
                          padding: EdgeInsets.all(8.w),
                          child:
                              (p.primaryImageUrl != null &&
                                  p.primaryImageUrl!.startsWith('http'))
                              ? Image.network(
                                  p.primaryImageUrl!,
                                  fit: BoxFit.contain,
                                  alignment: Alignment.center,
                                  filterQuality: FilterQuality.high,
                                  errorBuilder: (_, __, ___) => _imgFallback(),
                                )
                              : _imgFallback(),
                        ),
                      ),
                    ),

                    // TITLE
                    Padding(
                      padding: EdgeInsets.fromLTRB(8.w, 8.h, 8.w, 0),
                      child: Text(
                        p.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 12.5.sp,
                          height: 1.3,
                          color: Colors.black,
                        ),
                      ),
                    ),
                    const Spacer(),

                    // PRICE ROW
                    Padding(
                      padding: EdgeInsets.fromLTRB(8.w, 0, 8.w, 6.h),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          if (hasMrp)
                            Padding(
                              padding: EdgeInsets.only(right: 6.w),
                              child: Text(
                                "${p.price.currency} ${mrp.toStringAsFixed(0)}",
                                style: TextStyle(
                                  color: Colors.black45,
                                  fontSize: 11.sp, // was 12
                                  decoration: TextDecoration.lineThrough,
                                  height: 1.2,
                                ),
                              ),
                            ),
                          Text(
                            "${p.price.currency} ${sale.toStringAsFixed(0)}",
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 13.sp, // was 14
                              height: 1.2,
                              color: Colors.black,
                            ),
                          ),
                          const Spacer(),
                          if (!p.inStock)
                            Container(
                              padding: EdgeInsets.symmetric(
                                horizontal: 6.w,
                                vertical: 2.h,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.red.withOpacity(0.1),
                                borderRadius: BorderRadius.circular(6.r),
                              ),
                              child: Text(
                                "Out of stock",
                                style: TextStyle(
                                  color: Colors.red,
                                  fontSize: 9.sp, // was 10
                                  fontWeight: FontWeight.w600,
                                  height: 1.2,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                    SizedBox(height: 6.h),
                  ],
                ),
              ),

              // FAVORITE BTN (top-right heart)
              Positioned(
                top: 6.h,
                right: 6.w,
                child: Obx(() {
                  final isFav = favC.isFavorited(p.id);
                  return InkWell(
                    onTap: () async {
                      final result = await favC.toggleFavorite(p.id);
                      if (result == null) {
                        Get.snackbar(
                          'Login required',
                          'Please login first',
                          snackPosition: SnackPosition.BOTTOM,
                        );
                      } else if (result) {
                        CustomToast.show(
                          context: context,
                          message: 'Added to Favorites',
                          color: Colors.green,
                        );
                      } else {
                        CustomToast.show(
                          context: context,
                          message: 'Removed from Favorites',
                          color: Colors.red,
                        );
                      }
                    },
                    borderRadius: BorderRadius.circular(20.r),
                    child: Container(
                      height: 28.w, // was 32
                      width: 28.w,
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.8),
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.1),
                            blurRadius: 3.r,
                          ),
                        ],
                      ),
                      child: Icon(
                        isFav ? Icons.favorite : Icons.favorite_border,
                        color: isFav ? Colors.red : Colors.black54,
                        size: 18.sp, // was 20
                      ),
                    ),
                  );
                }),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _imgFallback() {
    return Container(
      color: const Color(0xFFEFEFEF),
      alignment: Alignment.center,
      child: Icon(
        Icons.image,
        size: 32.w, // was 40
        color: Colors.grey,
      ),
    );
  }
}

// ===================================================================
// SHIMMER SKELETONS FOR PRODUCT SCREEN FIRST LOAD
// ===================================================================

class _ProductScreenSkeleton extends StatelessWidget {
  const _ProductScreenSkeleton();

  @override
  Widget build(BuildContext context) {
    // We mimic the same scroll layout as real screen:
    // Search bar skeleton, filter row skeleton, grid skeleton.
    return CustomScrollView(
      slivers: [
        SliverToBoxAdapter(
          child: Padding(
            padding: EdgeInsets.fromLTRB(12.w, 12.h, 12.w, 8.h),
            child: const _SearchBarSkeleton(),
          ),
        ),
        SliverToBoxAdapter(
          child: Padding(
            padding: EdgeInsets.fromLTRB(12.w, 0, 12.w, 10.h),
            child: FiltersRowSkeleton(),
          ),
        ),
        SliverPadding(
          padding: EdgeInsets.fromLTRB(12.w, 0, 12.w, 12.h),
          sliver: SliverGrid(
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              mainAxisSpacing: 12.h,
              crossAxisSpacing: 12.w,
              childAspectRatio: 0.68,
            ),
            delegate: SliverChildBuilderDelegate((context, index) {
              // 6 skeleton cards
              if (index >= 6) return const SizedBox();
              return const ProductCardSkeleton();
            }, childCount: 6),
          ),
        ),
      ],
    );
  }
}

// shimmer box helper
class _ShimmerBox extends StatelessWidget {
  const _ShimmerBox({
    required this.height,
    required this.width,
    this.radius = 8,
  });

  final double height;
  final double width;
  final double radius;

  @override
  Widget build(BuildContext context) {
    return Shimmer.fromColors(
      baseColor: Colors.black12,
      highlightColor: Colors.white,
      period: const Duration(milliseconds: 1200),
      child: Container(
        height: height,
        width: width,
        decoration: BoxDecoration(
          color: Colors.black26,
          borderRadius: BorderRadius.circular(radius.r),
        ),
      ),
    );
  }
}

// shimmer circle helper
class _ShimmerCircle extends StatelessWidget {
  const _ShimmerCircle({required this.size});
  final double size;

  @override
  Widget build(BuildContext context) {
    return Shimmer.fromColors(
      baseColor: Colors.black12,
      highlightColor: Colors.white,
      period: const Duration(milliseconds: 1200),
      child: Container(
        width: size,
        height: size,
        decoration: const BoxDecoration(
          color: Colors.black26,
          shape: BoxShape.circle,
        ),
      ),
    );
  }
}

// skeleton for search bar
class _SearchBarSkeleton extends StatelessWidget {
  const _SearchBarSkeleton();

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 40.h, // was 44
      decoration: BoxDecoration(
        color: const Color(0xFFF4F5F7),
        borderRadius: BorderRadius.circular(10.r),
        border: Border.all(color: const Color(0xFFEAECEF), width: 1.w),
      ),
      padding: EdgeInsets.symmetric(horizontal: 10.w),
      child: Row(
        children: [
          _ShimmerCircle(size: 18.w),
          SizedBox(width: 8.w),
          Expanded(
            child: _ShimmerBox(
              height: 12.h,
              width: double.infinity,
              radius: 4.r,
            ),
          ),
          SizedBox(width: 8.w),
          _ShimmerCircle(size: 16.w),
        ],
      ),
    );
  }
}

// skeleton for filters row ("Filters chip" + "Sort dropdown" + badge)
class FiltersRowSkeleton extends StatelessWidget {
  const FiltersRowSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        // fake "Filters" chip
        Container(
          height: 32.h,
          padding: EdgeInsets.symmetric(horizontal: 12.w),
          decoration: BoxDecoration(
            color: const Color(0xFFF4F5F7),
            border: Border.all(color: const Color(0xFFEAECEF), width: 1.w),
            borderRadius: BorderRadius.circular(18.r),
          ),
          child: Row(
            children: [
              _ShimmerCircle(size: 16.w),
              SizedBox(width: 6.w),
              _ShimmerBox(height: 10.h, width: 40.w, radius: 4.r),
            ],
          ),
        ),
        SizedBox(width: 8.w),

        // fake sort dropdown chip
        Container(
          height: 32.h,
          padding: EdgeInsets.symmetric(horizontal: 10.w),
          decoration: BoxDecoration(
            color: const Color(0xFFF4F5F7),
            border: Border.all(color: const Color(0xFFEAECEF), width: 1.w),
            borderRadius: BorderRadius.circular(18.r),
          ),
          child: Row(
            children: [
              _ShimmerBox(height: 10.h, width: 70.w, radius: 4.r),
              SizedBox(width: 6.w),
              _ShimmerCircle(size: 14.w),
            ],
          ),
        ),
        const Spacer(),

        // fake "Clear" badge (small)
        Container(
          height: 26.h,
          padding: EdgeInsets.symmetric(horizontal: 10.w),
          decoration: BoxDecoration(
            color: const Color(0xFFEFF7F0),
            borderRadius: BorderRadius.circular(20.r),
          ),
          child: Row(
            children: [
              _ShimmerCircle(size: 14.w),
              SizedBox(width: 4.w),
              _ShimmerBox(height: 10.h, width: 30.w, radius: 4.r),
            ],
          ),
        ),
      ],
    );
  }
}

// skeleton product card (matches _ProductCard layout)
class ProductCardSkeleton extends StatelessWidget {
  const ProductCardSkeleton();

  @override
  Widget build(BuildContext context) {
    return Material(
      elevation: 1,
      borderRadius: BorderRadius.circular(12.r),
      clipBehavior: Clip.antiAlias,
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12.r),
          color: Colors.white,
        ),
        child: Stack(
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // image box
                AspectRatio(
                  aspectRatio: 1,
                  child: Container(
                    color: const Color(0xFFF5F5F5),
                    padding: EdgeInsets.all(8.w),
                    child: Shimmer.fromColors(
                      baseColor: Colors.black12,
                      highlightColor: Colors.white,
                      period: const Duration(milliseconds: 1200),
                      child: Container(
                        decoration: BoxDecoration(
                          color: Colors.black26,
                          borderRadius: BorderRadius.circular(8.r),
                        ),
                      ),
                    ),
                  ),
                ),

                // title line
                Padding(
                  padding: EdgeInsets.fromLTRB(8.w, 8.h, 40.w, 0),
                  child: _ShimmerBox(
                    height: 10.h,
                    width: double.infinity,
                    radius: 4.r,
                  ),
                ),

                const Spacer(),

                // bottom row (price + stock)
                Padding(
                  padding: EdgeInsets.fromLTRB(8.w, 0, 8.w, 6.h),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      _ShimmerBox(height: 10.h, width: 50.w, radius: 4.r),
                      const Spacer(),
                      _ShimmerBox(height: 10.h, width: 40.w, radius: 4.r),
                    ],
                  ),
                ),
                SizedBox(height: 6.h),
              ],
            ),

            // fav heart placeholder
            Positioned(
              top: 6.h,
              right: 6.w,
              child: Shimmer.fromColors(
                baseColor: Colors.black12,
                highlightColor: Colors.white,
                period: const Duration(milliseconds: 1200),
                child: Container(
                  height: 28.w,
                  width: 28.w,
                  decoration: const BoxDecoration(
                    color: Colors.black26,
                    shape: BoxShape.circle,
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
