// lib/repository/screens/home_screen.dart
import 'package:ecommerc_ui_kit/Services/agent_services.dart'; // ⬅️ IMPORTANT
import 'package:ecommerc_ui_kit/controller/cart_controller.dart';
import 'package:ecommerc_ui_kit/controller/favorite_controller.dart';
import 'package:ecommerc_ui_kit/controller/home_controller.dart';
import 'package:ecommerc_ui_kit/controller/product_controller.dart';
import 'package:ecommerc_ui_kit/models/product_model.dart';
import 'package:ecommerc_ui_kit/repository/screens/favorites_screen.dart';
import 'package:ecommerc_ui_kit/repository/screens/login/loginscreen.dart';
import 'package:ecommerc_ui_kit/repository/screens/product_detail.dart';
import 'package:ecommerc_ui_kit/repository/screens/search_screen.dart';
import 'package:ecommerc_ui_kit/repository/widgets/custom_toast.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:shimmer/shimmer.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final HomeController homeCtrl = Get.put(HomeController());
  final cartCtrl = Get.find<CartController>();
  final _search = TextEditingController();
  final _page = PageController();

  int _pageIndex = 0;

  int? _selectedCatIdx;
  String? _selectedCatId;
  bool _autoLoaded = false;

  // FILTER STATE (reactive)
  final RxString _searchQuery = ''.obs;
  final RxBool _inStockOnly = false.obs;
  final RxString _sortKey = 'relevant'.obs;

  final RxDouble _minPrice = 0.0.obs;
  final RxDouble _maxPrice = 0.0.obs;
  final Rx<RangeValues> _priceRange = const RangeValues(0, 0).obs;

  // Worker to listen for AgentService voice filters
  Worker? _vfWorker;

  final List<Map<String, String>> _offers = [
    {
      "title": "25% Discount",
      "subtitle": "For a cozy yellow set!",
      "img":
          "https://images.unsplash.com/photo-1505691938895-1758d7feb511?q=80&w=1200",
    },
    {
      "title": "35% Discount",
      "subtitle": "Shop New Collection",
      "img":
          "https://images.unsplash.com/photo-1501045661006-fcebe0257c3f?q=80&w=1200",
    },
    {
      "title": "New Arrival",
      "subtitle": "Nordic Furniture",
      "img":
          "https://images.unsplash.com/photo-1493666438817-866a91353ca9?q=80&w=1200",
    },
  ];

  @override
  void initState() {
    super.initState();
    cartCtrl.fetchCount();
    homeCtrl.getusername();

    try {
      final agent = Get.find<AgentService>();
      _vfWorker = ever<VoiceFilter?>(agent.voiceFilterRx, (vf) async {
        if (vf == null) return;
        await _applyVoiceFilter(vf);
      });
    } catch (_) {}
  }

  @override
  void dispose() {
    _vfWorker?.dispose();
    _search.dispose();
    _page.dispose();
    super.dispose();
  }

  Future<void> _loadProductsFor(
    String categoryId, {
    bool resetRange = false,
  }) async {
    _selectedCatId = categoryId;

    final ctrl = Get.isRegistered<ProductController>(tag: categoryId)
        ? Get.find<ProductController>(tag: categoryId)
        : Get.put(ProductController(categoryId: categoryId), tag: categoryId);

    await ctrl.fetchInitial(context);
    _initPriceRangeFrom(ctrl, resetRange: resetRange);
    setState(() {});
  }

  void _ensureFirstCategoryLoaded() {
    if (_autoLoaded) return;
    final cats = homeCtrl.categories;
    if (cats.isNotEmpty && _selectedCatId == null) {
      _autoLoaded = true; // run once
      _selectedCatIdx = 0;
      final firstId = cats.first.id;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _loadProductsFor(firstId, resetRange: true);
      });
    }
  }

  void _initPriceRangeFrom(ProductController ctrl, {bool resetRange = false}) {
    if (ctrl.items.isEmpty) return;
    final prices = ctrl.items.map((p) => p.price.sale.toDouble()).toList()
      ..sort();
    final lo = prices.first;
    final hi = prices.last;

    _minPrice.value = lo;
    _maxPrice.value = hi;

    final currentRange = _priceRange.value;
    if (resetRange || (currentRange.start == 0 && currentRange.end == 0)) {
      _priceRange.value = RangeValues(lo, hi);
    } else {
      final newStart = currentRange.start.clamp(lo, hi).toDouble();
      final newEnd = currentRange.end.clamp(lo, hi).toDouble();
      if (newStart > newEnd) {
        _priceRange.value = RangeValues(lo, hi);
      } else {
        _priceRange.value = RangeValues(newStart, newEnd);
      }
    }
  }

  List<Product> _filteredItems(ProductController ctrl) {
    final q = _searchQuery.value.trim().toLowerCase();
    final pr = _priceRange.value;

    var list = ctrl.items.where((p) {
      final titleMatch = p.title.toLowerCase().contains(q);
      final brandMatch = (p.brand ?? '').toLowerCase().contains(q);
      final tagMatch = p.tags.any((t) => t.toLowerCase().contains(q));
      final okText = q.isEmpty || titleMatch || brandMatch || tagMatch;

      final price = p.price.sale.toDouble();
      final okPrice = price >= pr.start && price <= pr.end;

      final okStock = !_inStockOnly.value || p.inStock;

      return okText && okPrice && okStock;
    }).toList();

    switch (_sortKey.value) {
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

  void _openFiltersSheet() {
    Get.bottomSheet(
      Obx(() {
        final pr = _priceRange.value;
        return Container(
          padding: EdgeInsets.fromLTRB(16.w, 12.h, 16.w, 24.h),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(20.r)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 34.w,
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
                  ),
                ),
              ),
              SizedBox(height: 16.h),
              SwitchListTile.adaptive(
                contentPadding: EdgeInsets.zero,
                title: Text("In stock only", style: TextStyle(fontSize: 13.sp)),
                value: _inStockOnly.value,
                activeColor: Colors.black87,
                onChanged: (v) => _inStockOnly.value = v,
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
                min: _minPrice.value,
                max: _maxPrice.value,
                divisions: (_maxPrice.value - _minPrice.value)
                    .clamp(1, 100)
                    .toInt(),
                activeColor: Colors.black87,
                labels: RangeLabels(
                  pr.start.toStringAsFixed(0),
                  pr.end.toStringAsFixed(0),
                ),
                onChanged: (v) => _priceRange.value = v,
              ),
              SizedBox(height: 8.h),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        padding: EdgeInsets.symmetric(vertical: 10.h),
                        side: BorderSide(color: Colors.black12, width: 1.w),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8.r),
                        ),
                      ),
                      onPressed: () {
                        _inStockOnly.value = false;
                        _sortKey.value = 'relevant';
                        _priceRange.value = RangeValues(
                          _minPrice.value,
                          _maxPrice.value,
                        );
                      },
                      child: Text(
                        "Reset",
                        style: TextStyle(
                          fontSize: 13.sp,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                  SizedBox(width: 12.w),
                  Expanded(
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.black87,
                        padding: EdgeInsets.symmetric(vertical: 10.h),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8.r),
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

  void _clearAllFilters() {
    _inStockOnly.value = false;
    _sortKey.value = 'relevant';
    _searchQuery.value = '';
    _search.clear();
    _priceRange.value = RangeValues(_minPrice.value, _maxPrice.value);
  }

  /// 👂 Apply AI-provided filters onto Home UI
  Future<void> _applyVoiceFilter(VoiceFilter vf) async {
    // 1) Select category if specified (best-effort match)
    String? desiredCatId;
    int? desiredCatIdx;
    if ((vf.categoryKeyword?.isNotEmpty ?? false)) {
      final key = vf.categoryKeyword!.toLowerCase();
      final cats = homeCtrl.categories;
      for (var i = 0; i < cats.length; i++) {
        final t = cats[i].title.toLowerCase();
        if (t.contains(key) ||
            (key == 'mobile' && (t.contains('phone') || t.contains('smart')))) {
          desiredCatId = cats[i].id;
          desiredCatIdx = i;
          break;
        }
      }
    }

    // fallback to currently selected or first
    if (desiredCatId == null) {
      if (_selectedCatId != null) {
        desiredCatId = _selectedCatId!;
        desiredCatIdx = _selectedCatIdx ?? 0;
      } else if (homeCtrl.categories.isNotEmpty) {
        desiredCatId = homeCtrl.categories.first.id;
        desiredCatIdx = 0;
      }
    }

    if (desiredCatId == null) return; // no categories yet

    // switch category (and reset range from products)
    setState(() => _selectedCatIdx = desiredCatIdx);
    await _loadProductsFor(desiredCatId, resetRange: true);

    // 2) Text/brand query
    if ((vf.query?.trim().isNotEmpty ?? false)) {
      _search.text = vf.query!;
      _searchQuery.value = vf.query!.toLowerCase();
    } else {
      _search.clear();
      _searchQuery.value = '';
    }

    // 3) In-stock flag
    if (vf.inStockOnly != null) {
      _inStockOnly.value = vf.inStockOnly!;
    }

    // 4) Price logic (clamp to known slider bounds)
    final lo = _minPrice.value;
    final hi = _maxPrice.value;
    RangeValues newRange = _priceRange.value;

    switch (vf.priceOp) {
      case 'lt':
        final v = (vf.priceA ?? hi).clamp(lo, hi).toDouble();
        newRange = RangeValues(lo, v);
        break;
      case 'gt':
        final v = (vf.priceA ?? lo).clamp(lo, hi).toDouble();
        newRange = RangeValues(v, hi);
        break;
      case 'between':
        final a = (vf.priceA ?? lo).clamp(lo, hi).toDouble();
        final b = (vf.priceB ?? hi).clamp(lo, hi).toDouble();
        final s = a <= b ? a : b;
        final e = a <= b ? b : a;
        newRange = RangeValues(s, e);
        break;
      case 'eq':
        final v = (vf.priceA ?? lo).clamp(lo, hi).toDouble();
        newRange = RangeValues(v, v);
        break;
      default:
        // keep resetRange defaults that were set by _loadProductsFor
        break;
    }

    _priceRange.value = newRange;

    // Optional UX: scroll to "Products" area automatically (no-op here)
    // You can add a ScrollController if needed to jump down.
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF7F7F7),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () async {
            await homeCtrl.refreshCategories(context);

            if (_selectedCatId != null &&
                Get.isRegistered<ProductController>(tag: _selectedCatId!)) {
              final pc = Get.find<ProductController>(tag: _selectedCatId!);
              await pc.fetchInitial(context);
              _initPriceRangeFrom(pc, resetRange: false);
            }
          },
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: EdgeInsets.fromLTRB(16.w, 12.h, 16.w, 16.h),
            children: [
              // =============== TOP ROW ===============
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Obx(() {
                    final name = homeCtrl.username.value.trim();

                    if (name.isEmpty) {
                      return InkWell(
                        onTap: () => Get.to(LoginScreen()),
                        child: Text(
                          "Login first",
                          style: TextStyle(
                            fontSize: 14.sp,
                            fontWeight: FontWeight.w700,
                            color: Colors.black87,
                          ),
                        ),
                      );
                    }

                    return Row(
                      children: [
                        CircleAvatar(
                          radius: 20.r,
                          backgroundImage: const NetworkImage(
                            "https://images.unsplash.com/photo-1544005313-94ddf0286df2?q=80&w=300",
                          ),
                        ),
                        SizedBox(width: 10.w),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              "Welcome,",
                              style: TextStyle(
                                color: Colors.black54,
                                fontSize: 12.sp,
                                fontWeight: FontWeight.w400,
                              ),
                            ),
                            Text(
                              name,
                              style: TextStyle(
                                fontSize: 14.sp,
                                fontWeight: FontWeight.w700,
                                color: Colors.black,
                              ),
                            ),
                          ],
                        ),
                      ],
                    );
                  }),

                  const Spacer(),

                  InkWell(
                    onTap: () => Get.to(() => const SearchScreen()),
                    child: Container(
                      height: 34.h,
                      width: 34.h,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(10.r),
                        boxShadow: [
                          BoxShadow(
                            blurRadius: 8.r,
                            color: const Color(0x14000000),
                            offset: Offset(0, 3.h),
                          ),
                        ],
                      ),
                      child: Icon(
                        Icons.search,
                        size: 20.sp,
                        color: Colors.black87,
                      ),
                    ),
                  ),

                  SizedBox(width: 10.w),

                  InkWell(
                    onTap: () {
                      Get.to(
                        () => FavoritesScreen(),
                        transition: Transition.rightToLeft,
                        duration: const Duration(milliseconds: 600),
                        curve: Curves.easeOutCubic,
                      );
                    },
                    child: Container(
                      height: 34.h,
                      width: 34.h,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(10.r),
                        boxShadow: [
                          BoxShadow(
                            blurRadius: 8.r,
                            color: const Color(0x14000000),
                            offset: Offset(0, 3.h),
                          ),
                        ],
                      ),
                      child: Icon(
                        Icons.favorite_border,
                        size: 20.sp,
                        color: Colors.black87,
                      ),
                    ),
                  ),
                ],
              ),

              SizedBox(height: 14.h),

              // ================== SEARCH BAR ==================
              Container(
                height: 44.h,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12.r),
                  boxShadow: [
                    BoxShadow(
                      blurRadius: 10.r,
                      color: const Color(0x12000000),
                      offset: Offset(0, 4.h),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    SizedBox(width: 10.w),
                    Icon(Icons.search, color: Colors.black54, size: 20.sp),
                    SizedBox(width: 6.w),
                    Expanded(
                      child: TextField(
                        controller: _search,
                        style: TextStyle(fontSize: 13.sp),
                        onChanged: (val) => _searchQuery.value = val,
                        decoration: InputDecoration(
                          hintText: "Search products",
                          hintStyle: TextStyle(
                            fontSize: 13.sp,
                            color: Colors.black38,
                          ),
                          border: InputBorder.none,
                          isDense: true,
                          contentPadding: EdgeInsets.zero,
                        ),
                      ),
                    ),
                    if (_search.text.isNotEmpty)
                      InkWell(
                        onTap: () {
                          _search.clear();
                          _searchQuery.value = '';
                        },
                        child: Padding(
                          padding: EdgeInsets.all(6.w),
                          child: Icon(
                            Icons.close_rounded,
                            size: 16.sp,
                            color: Colors.black45,
                          ),
                        ),
                      ),
                    IconButton(
                      padding: EdgeInsets.symmetric(horizontal: 8.w),
                      constraints: const BoxConstraints(),
                      iconSize: 20.sp,
                      onPressed: _openFiltersSheet,
                      icon: Icon(
                        Icons.tune_rounded,
                        color: Colors.black87,
                        size: 20.sp,
                      ),
                    ),
                  ],
                ),
              ),

              SizedBox(height: 16.h),

              _SectionTitle("Special Offers"),
              SizedBox(height: 10.h),

              SizedBox(
                height: 140.h,
                child: PageView.builder(
                  controller: _page,
                  onPageChanged: (i) => setState(() => _pageIndex = i),
                  itemCount: _offers.length,
                  itemBuilder: (_, i) {
                    final o = _offers[i];
                    return _OfferCard(
                      title: o["title"]!,
                      subtitle: o["subtitle"]!,
                      image: o["img"]!,
                    );
                  },
                ),
              ),
              SizedBox(height: 6.h),
              _Dots(count: _offers.length, active: _pageIndex),

              SizedBox(height: 16.h),

              // ================== CATEGORIES ==================
              Obx(() {
                _ensureFirstCategoryLoaded();

                if (homeCtrl.isLoading.value)
                  return const _CategoryShimmerRow();

                if (homeCtrl.error.value != null) {
                  return Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Failed to load categories: ${homeCtrl.error.value}',
                          style: TextStyle(color: Colors.red, fontSize: 12.sp),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      SizedBox(width: 8.w),
                      TextButton(
                        onPressed: () => homeCtrl.fetchCategories(),
                        child: Text('Retry', style: TextStyle(fontSize: 12.sp)),
                      ),
                    ],
                  );
                }

                final cats = homeCtrl.categories;
                if (cats.isEmpty) {
                  return SizedBox(
                    height: 36.h,
                    child: Center(
                      child: Text(
                        'No categories found',
                        style: TextStyle(fontSize: 13.sp),
                      ),
                    ),
                  );
                }

                return SizedBox(
                  height: 36.h,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: cats.length,
                    separatorBuilder: (_, __) => SizedBox(width: 8.w),
                    itemBuilder: (_, i) {
                      final c = cats[i];
                      final selected = _selectedCatIdx == i;
                      return GestureDetector(
                        onTap: () async {
                          setState(() => _selectedCatIdx = i);

                          _inStockOnly.value = false;
                          _sortKey.value = 'relevant';
                          _searchQuery.value = '';
                          _search.clear();

                          await _loadProductsFor(c.id, resetRange: true);
                        },
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 180),
                          padding: EdgeInsets.symmetric(
                            horizontal: 12.w,
                            vertical: 6.h,
                          ),
                          decoration: BoxDecoration(
                            color: selected ? Colors.black87 : Colors.white,
                            borderRadius: BorderRadius.circular(10.r),
                            border: Border.all(
                              color: selected
                                  ? Colors.transparent
                                  : const Color(0xFFE7E7E7),
                              width: 1.w,
                            ),
                            boxShadow: selected
                                ? [
                                    BoxShadow(
                                      blurRadius: 8.r,
                                      color: const Color(0x1A000000),
                                      offset: Offset(0, 4.h),
                                    ),
                                  ]
                                : null,
                          ),
                          child: Row(
                            children: [
                              SizedBox(
                                width: 110.w,
                                child: Text(
                                  c.title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: selected
                                        ? Colors.white
                                        : Colors.black87,
                                    fontWeight: selected
                                        ? FontWeight.w700
                                        : FontWeight.w600,
                                    fontSize: 13.sp,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                );
              }),

              SizedBox(height: 16.h),

              Row(children: [_SectionTitle("Products"), const Spacer()]),
              SizedBox(height: 10.h),

              Builder(
                builder: (_) {
                  if (_selectedCatId == null)
                    return const _ProductGridShimmer();

                  if (!Get.isRegistered<ProductController>(
                    tag: _selectedCatId!,
                  )) {
                    return const _ProductGridShimmer();
                  }

                  final prodCtrl = Get.find<ProductController>(
                    tag: _selectedCatId!,
                  );

                  return Obx(() {
                    if (prodCtrl.isLoading.value && prodCtrl.items.isEmpty) {
                      return const _ProductGridShimmer();
                    }

                    if (prodCtrl.error.isNotEmpty && prodCtrl.items.isEmpty) {
                      return Center(
                        child: Text(
                          prodCtrl.error.value,
                          style: TextStyle(fontSize: 13.sp),
                        ),
                      );
                    }

                    final items = _filteredItems(prodCtrl);
                    if (items.isEmpty) {
                      return Center(
                        child: Text(
                          "No products found.",
                          style: TextStyle(fontSize: 13.sp),
                        ),
                      );
                    }

                    return NotificationListener<ScrollNotification>(
                      onNotification: (sn) {
                        if (sn.metrics.pixels >=
                            sn.metrics.maxScrollExtent - 200) {
                          prodCtrl.fetchMore(context);
                        }
                        return false;
                      },
                      child: GridView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: items.length,
                        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          mainAxisSpacing: 10.h,
                          crossAxisSpacing: 10.w,
                          childAspectRatio: 0.72,
                        ),
                        itemBuilder: (_, i) {
                          final p = items[i];
                          return _HomeProductCard(product: p);
                        },
                      ),
                    );
                  });
                },
              ),

              if (_selectedCatId != null &&
                  Get.isRegistered<ProductController>(tag: _selectedCatId!))
                Obx(() {
                  final prodCtrl = Get.find<ProductController>(
                    tag: _selectedCatId!,
                  );
                  return prodCtrl.isLoading.value
                      ? Padding(
                          padding: EdgeInsets.symmetric(vertical: 16.h),
                          child: const Center(
                            child: CircularProgressIndicator(),
                          ),
                        )
                      : const SizedBox.shrink();
                }),
            ],
          ),
        ),
      ),
    );
  }
}

/* ---------------- Small widgets below ---------------- */

class _SectionTitle extends StatelessWidget {
  final String text;
  const _SectionTitle(this.text, {super.key});

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15.sp),
    );
  }
}

class _OfferCard extends StatelessWidget {
  const _OfferCard({
    required this.title,
    required this.subtitle,
    required this.image,
    super.key,
  });

  final String title;
  final String subtitle;
  final String image;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: EdgeInsets.only(right: 10.w),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14.r),
        image: DecorationImage(image: NetworkImage(image), fit: BoxFit.cover),
      ),
      child: Container(
        padding: EdgeInsets.all(12.w),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14.r),
          gradient: LinearGradient(
            colors: [Colors.black.withOpacity(.28), Colors.transparent],
            begin: Alignment.bottomCenter,
            end: Alignment.center,
          ),
        ),
        child: Align(
          alignment: Alignment.bottomLeft,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 16.sp,
                  fontWeight: FontWeight.w800,
                  height: 1.2,
                ),
              ),
              SizedBox(height: 4.h),
              Text(
                subtitle,
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 11.sp,
                  height: 1.2,
                  fontWeight: FontWeight.w400,
                ),
              ),
              SizedBox(height: 8.h),
              ElevatedButton(
                onPressed: () {},
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.black38,
                  padding: EdgeInsets.symmetric(
                    horizontal: 14.w,
                    vertical: 7.h,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8.r),
                  ),
                ),
                child: Text(
                  "Learn More",
                  style: TextStyle(
                    fontSize: 12.sp,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Dots extends StatelessWidget {
  final int count;
  final int active;
  const _Dots({required this.count, required this.active, super.key});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(
        count,
        (i) => AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          width: i == active ? 14.w : 5.w,
          height: 5.h,
          margin: EdgeInsets.symmetric(horizontal: 3.w),
          decoration: BoxDecoration(
            color: i == active ? Colors.black87 : Colors.black26,
            borderRadius: BorderRadius.circular(6.r),
          ),
        ),
      ),
    );
  }
}

/* ===================== PRODUCT CARD ===================== */

class _HomeProductCard extends StatefulWidget {
  final Product product;
  const _HomeProductCard({required this.product, super.key});

  @override
  State<_HomeProductCard> createState() => _HomeProductCardState();
}

class _HomeProductCardState extends State<_HomeProductCard> {
  final FavoriteController favC = Get.find<FavoriteController>();
  bool _pressed = false;

  Route _buildProductRoute(Product p) {
    return PageRouteBuilder(
      transitionDuration: const Duration(milliseconds: 800),
      reverseTransitionDuration: const Duration(milliseconds: 800),
      pageBuilder: (context, animation, secondaryAnimation) {
        return ProductDetailScreen(product: p);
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
    setState(() {
      _pressed = false;
    });
    await Future.delayed(const Duration(milliseconds: 30));
    Navigator.of(context).push(_buildProductRoute(widget.product));
  }

  @override
  Widget build(BuildContext context) {
    final pModel = widget.product;
    final p = pModel.price.sale.toDouble();
    final mrp = pModel.price.mrp.toDouble();
    final hasMrp = mrp > p;

    return AnimatedScale(
      duration: const Duration(milliseconds: 120),
      curve: Curves.easeOutCubic,
      scale: _pressed ? 0.97 : 1.0,
      child: Material(
        color: Colors.white,
        elevation: 0,
        borderRadius: BorderRadius.circular(10.r),
        clipBehavior: Clip.antiAlias,
        child: Ink(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(10.r),
            color: Colors.white,
            boxShadow: [
              BoxShadow(
                blurRadius: 8.r,
                color: const Color(0x0D000000),
                offset: Offset(0, 4.h),
              ),
            ],
          ),
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapDown: (_) => setState(() => _pressed = true),
            onTapCancel: () => setState(() => _pressed = false),
            onTapUp: (_) => _goToDetail(),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Stack(
                  children: [
                    AspectRatio(
                      aspectRatio: 1,
                      child: Hero(
                        tag: "prod-image-${pModel.id}",
                        child: Container(
                          color: Colors.white,
                          padding: EdgeInsets.all(8.w),
                          child:
                              (pModel.primaryImageUrl != null &&
                                  pModel.primaryImageUrl!.startsWith('http'))
                              ? Image.network(
                                  pModel.primaryImageUrl!,
                                  fit: BoxFit.contain,
                                  alignment: Alignment.center,
                                  filterQuality: FilterQuality.high,
                                  errorBuilder: (_, __, ___) => _imgFallback(),
                                )
                              : _imgFallback(),
                        ),
                      ),
                    ),
                    Positioned(
                      top: 6.h,
                      right: 6.w,
                      child: Obx(() {
                        final isFav = favC.isFavorited(pModel.id);
                        return InkWell(
                          onTap: () async {
                            final result = await favC.toggleFavorite(pModel.id);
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
                            height: 28.h,
                            width: 28.h,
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
                              size: 16.sp,
                            ),
                          ),
                        );
                      }),
                    ),
                  ],
                ),

                Padding(
                  padding: EdgeInsets.fromLTRB(8.w, 8.h, 8.w, 0),
                  child: Text(
                    pModel.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 13.sp,
                      height: 1.25,
                    ),
                  ),
                ),

                const Spacer(),

                Padding(
                  padding: EdgeInsets.fromLTRB(8.w, 0, 8.w, 8.h),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      if (hasMrp)
                        Padding(
                          padding: EdgeInsets.only(right: 6.w),
                          child: Text(
                            "${pModel.price.currency} ${mrp.toStringAsFixed(0)}",
                            style: TextStyle(
                              color: Colors.black45,
                              fontSize: 11.sp,
                              decoration: TextDecoration.lineThrough,
                              height: 1.2,
                            ),
                          ),
                        ),
                      Text(
                        "${pModel.price.currency} ${p.toStringAsFixed(0)}",
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 13.sp,
                          height: 1.2,
                        ),
                      ),
                      const Spacer(),
                      if (!pModel.inStock)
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
                              fontSize: 9.sp,
                              fontWeight: FontWeight.w600,
                              height: 1.2,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _imgFallback() {
    return Center(
      child: Icon(Icons.image_outlined, size: 32.sp, color: Colors.black26),
    );
  }
}

/* ===================== SHIMMER STATES ===================== */

class _CategoryShimmerRow extends StatelessWidget {
  const _CategoryShimmerRow({super.key});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 36.h,
      child: Shimmer.fromColors(
        baseColor: Colors.black12,
        highlightColor: Colors.white,
        period: const Duration(milliseconds: 1200),
        child: Row(
          children: List.generate(3, (i) {
            return Container(
              margin: EdgeInsets.only(right: i == 2 ? 0 : 8.w),
              padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 6.h),
              decoration: BoxDecoration(
                color: Colors.black26,
                borderRadius: BorderRadius.circular(10.r),
              ),
              width: 100.w,
            );
          }),
        ),
      ),
    );
  }
}

class _ProductGridShimmer extends StatelessWidget {
  const _ProductGridShimmer({super.key});

  @override
  Widget build(BuildContext context) {
    final fake = List<int>.generate(4, (i) => i);
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: fake.length,
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        mainAxisSpacing: 10.h,
        crossAxisSpacing: 10.w,
        childAspectRatio: 0.72,
      ),
      itemBuilder: (_, __) {
        return const _ProductCardSkeleton();
      },
    );
  }
}

class _ProductCardSkeleton extends StatelessWidget {
  const _ProductCardSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      elevation: 0,
      borderRadius: BorderRadius.circular(10.r),
      clipBehavior: Clip.antiAlias,
      child: Ink(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(10.r),
          color: Colors.white,
          boxShadow: [
            BoxShadow(
              blurRadius: 8.r,
              color: const Color(0x0D000000),
              offset: Offset(0, 4.h),
            ),
          ],
        ),
        child: Shimmer.fromColors(
          baseColor: Colors.black12,
          highlightColor: Colors.white,
          period: const Duration(milliseconds: 1200),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AspectRatio(
                aspectRatio: 1,
                child: Container(
                  margin: EdgeInsets.all(8.w),
                  decoration: BoxDecoration(
                    color: Colors.black26,
                    borderRadius: BorderRadius.circular(8.r),
                  ),
                ),
              ),
              Padding(
                padding: EdgeInsets.fromLTRB(8.w, 8.h, 8.w, 0),
                child: Container(
                  height: 10.h,
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: Colors.black26,
                    borderRadius: BorderRadius.circular(4.r),
                  ),
                ),
              ),
              Padding(
                padding: EdgeInsets.fromLTRB(8.w, 6.h, 40.w, 0),
                child: Container(
                  height: 10.h,
                  decoration: BoxDecoration(
                    color: Colors.black26,
                    borderRadius: BorderRadius.circular(4.r),
                  ),
                ),
              ),
              const Spacer(),
              Padding(
                padding: EdgeInsets.fromLTRB(8.w, 0, 8.w, 8.h),
                child: Row(
                  children: [
                    Container(
                      height: 10.h,
                      width: 44.w,
                      decoration: BoxDecoration(
                        color: Colors.black26,
                        borderRadius: BorderRadius.circular(4.r),
                      ),
                    ),
                    const Spacer(),
                    Container(
                      height: 12.h,
                      width: 36.w,
                      decoration: BoxDecoration(
                        color: Colors.black26,
                        borderRadius: BorderRadius.circular(4.r),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
