// lib/repository/screens/product_screen.dart

import 'package:ecommerc_ui_kit/controller/searchable_product_controller.dart';
import 'package:ecommerc_ui_kit/models/product_model.dart';
import 'package:ecommerc_ui_kit/repository/screens/products_list.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

class SearchableProductScreen extends StatefulWidget {
  final String? categoryId;
  final String? initialQuery;

  const SearchableProductScreen({
    super.key,
    this.categoryId,
    this.initialQuery,
  });

  @override
  State<SearchableProductScreen> createState() =>
      _SearchableProductScreenState();
}

class _SearchableProductScreenState extends State<SearchableProductScreen> {
  late final SearchableProductController ctrl;

  final RxBool inStockOnly = false.obs;
  final RxString sortKey = 'relevant'.obs;
  final RxDouble minPrice = 0.0.obs;
  final RxDouble maxPrice = 0.0.obs;
  final Rx<RangeValues> priceRange = const RangeValues(0, 0).obs;

  @override
  void initState() {
    super.initState();
    final tag = (widget.categoryId?.isNotEmpty ?? false)
        ? "cat:${widget.categoryId}"
        : (widget.initialQuery?.isNotEmpty ?? false)
        ? "q:${widget.initialQuery}"
        : "all";

    ctrl = Get.put(
      SearchableProductController(
        categoryId: widget.categoryId,
        initialQuery: widget.initialQuery,
      ),
      tag: tag,
    );

    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (ctrl.items.isEmpty && !ctrl.isLoading.value) {
        await ctrl.fetchInitial(context);
      }
      _initPriceRange();
    });

    ever(ctrl.items, (_) => _initPriceRange());
  }

  void _initPriceRange() {
    if (ctrl.items.isEmpty) return;
    final prices = ctrl.items.map((e) => e.price.sale.toDouble()).toList()
      ..sort();
    final lo = prices.first, hi = prices.last;

    if (minPrice.value == 0 && maxPrice.value == 0) {
      minPrice.value = lo;
      maxPrice.value = hi;
      priceRange.value = RangeValues(lo, hi);
    } else {
      final s = priceRange.value.start.clamp(lo, hi).toDouble();
      final e = priceRange.value.end.clamp(lo, hi).toDouble();
      priceRange.value = RangeValues(s, e);
    }
  }

  // filter (no text filter now)
  List<Product> filteredItems() {
    final pr = priceRange.value;
    var list = ctrl.items.where((p) {
      final price = p.price.sale.toDouble();
      final okPrice = price >= pr.start && price <= pr.end;
      final okStock = !inStockOnly.value || p.inStock;
      return okPrice && okStock;
    }).toList();

    switch (sortKey.value) {
      case 'price_low':
        list.sort((a, b) => a.price.sale.compareTo(b.price.sale));
        break;
      case 'price_high':
        list.sort((a, b) => b.price.sale.compareTo(a.price.sale));
        break;
      case 'newest':
        break;
      default:
        break;
    }
    return list;
  }

  @override
  Widget build(BuildContext context) {
    const dark = Colors.black87;

    return Scaffold(
      appBar: AppBar(
        backgroundColor: dark,
        centerTitle: true,
        title: Text(
          widget.initialQuery?.isNotEmpty == true
              ? "Results for “${widget.initialQuery}”"
              : "Products",
          style: TextStyle(
            fontWeight: FontWeight.w700,
            fontSize: 15.sp,
            height: 1.2,
            color: Colors.white,
          ),
        ),
      ),
      body: Obx(() {
        if (ctrl.isLoading.value && ctrl.items.isEmpty) {
          return const _ProductScreenSkeletonWithoutSearch();
        }
        if (ctrl.error.isNotEmpty && ctrl.items.isEmpty) {
          return Center(child: Text(ctrl.error.value));
        }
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
              if ((widget.initialQuery ?? "").isNotEmpty)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(12.w, 12.h, 12.w, 8.h),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: 12.w,
                          vertical: 6.h,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF4F5F7),
                          borderRadius: BorderRadius.circular(20.r),
                          border: Border.all(color: const Color(0xFFEAECEF)),
                        ),
                        child: Text(
                          "Keyword: ${widget.initialQuery}",
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 12.sp,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),

              // --- filters row (unchanged) ---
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
                              priceRange.value.start > minPrice.value ||
                              priceRange.value.end < maxPrice.value ||
                              sortKey.value != 'relevant',
                          onClear: () {
                            inStockOnly.value = false;
                            sortKey.value = 'relevant';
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
                    return ProductCard(product: items[index]);
                  }, childCount: items.length),
                ),
              ),

              // --- bottom loader ---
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
                    fontSize: 15.sp,
                    height: 1.2,
                  ),
                ),
              ),
              SizedBox(height: 16.h),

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

              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    "Price range",
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 13.sp,
                    ),
                  ),
                  Text(
                    "PKR ${pr.start.toStringAsFixed(0)} – ${pr.end.toStringAsFixed(0)}",
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 12.sp,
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

// ===================== UI Pieces reused (same as your code) =====================
// _ChipButton, _ChipDropdown, FilterBadge, _ProductCard ...
// (reuse exactly as in your existing file)

/// Skeleton without search bar
class _ProductScreenSkeletonWithoutSearch extends StatelessWidget {
  const _ProductScreenSkeletonWithoutSearch();

  @override
  Widget build(BuildContext context) {
    return CustomScrollView(
      slivers: [
        // no search skeleton now
        SliverToBoxAdapter(
          child: Padding(
            padding: EdgeInsets.fromLTRB(12.w, 12.h, 12.w, 10.h),
            child: const FiltersRowSkeleton(),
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
              if (index >= 6) return const SizedBox();
              return const ProductCardSkeleton();
            }, childCount: 6),
          ),
        ),
      ],
    );
  }
}
