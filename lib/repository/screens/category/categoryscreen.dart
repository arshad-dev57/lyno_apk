// lib/repository/screens/category/category_screen.dart
import 'package:cached_network_image/cached_network_image.dart';
import 'package:ecommerc_ui_kit/controller/category_controller.dart';
import 'package:ecommerc_ui_kit/repository/screens/products_list.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:shimmer/shimmer.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

class CategoryScreen extends StatefulWidget {
  CategoryScreen({super.key});

  final CategoryController ctrl = Get.put(CategoryController());

  @override
  State<CategoryScreen> createState() => _CategoryScreenState();
}

class _CategoryScreenState extends State<CategoryScreen> {
  int selectedGroup = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (widget.ctrl.groups.isEmpty && !widget.ctrl.isLoading.value) {
        widget.ctrl.fetchCatalog(context);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    const sidebarBg = Color(0xFFF6F6F6);
    const green = Color(0xFF2BB24C);

    return Scaffold(
      appBar: AppBar(
        elevation: 0,
        backgroundColor: Colors.white,
        centerTitle: false,
        title: Text(
          "Categories",
          style: TextStyle(
            color: Colors.black,
            fontWeight: FontWeight.w700,
            fontSize: 15.sp, // was 16-ish
            height: 1.2,
          ),
        ),
      ),
      backgroundColor: Colors.white,
      body: Obx(() {
        // ---------- LOADING STATE WITH SHIMMER ----------
        if (widget.ctrl.isLoading.value && widget.ctrl.groups.isEmpty) {
          return const _CategoryPageSkeleton();
        }

        // ---------- ERROR STATE ----------
        if (widget.ctrl.error.isNotEmpty && widget.ctrl.groups.isEmpty) {
          return Center(child: Text(widget.ctrl.error.value));
        }

        final groups = widget.ctrl.groups;
        if (groups.isEmpty) {
          return const Center(child: Text("No categories yet"));
        }

        // clamp index in case of weird state
        if (selectedGroup < 0 || selectedGroup >= groups.length) {
          selectedGroup = 0;
        }

        final cats = groups[selectedGroup].categories ?? const [];

        return Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // ---------- LEFT SIDEBAR ----------
            Container(
              width: 110.w, // was 120
              color: sidebarBg,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SizedBox(height: 8.h),
                  Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: 12.w,
                      vertical: 6.h,
                    ),
                    child: Text(
                      "Just for You",
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 11.sp, // was 12
                        height: 1.2,
                        color: Colors.black,
                      ),
                    ),
                  ),
                  Divider(height: 1.h),
                  Expanded(
                    child: ListView.builder(
                      padding: EdgeInsets.symmetric(vertical: 4.h),
                      itemCount: groups.length,
                      itemBuilder: (context, i) {
                        final isSel = i == selectedGroup;
                        final title = groups[i].title ?? 'Group ${i + 1}';
                        return _SideTab(
                          label: title,
                          selected: isSel,
                          onTap: () => setState(() => selectedGroup = i),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),

            // ---------- RIGHT CONTENT ----------
            Expanded(
              child: CustomScrollView(
                slivers: [
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: EdgeInsets.fromLTRB(12.w, 10.h, 12.w, 6.h),
                      child: Text(
                        "Picks for You",
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 15.sp, // was 16
                          height: 1.2,
                          color: Colors.black,
                        ),
                      ),
                    ),
                  ),

                  // grid of subcategories
                  SliverPadding(
                    padding: EdgeInsets.fromLTRB(10.w, 6.h, 10.w, 20.h),
                    sliver: SliverGrid(
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 3,
                        mainAxisSpacing: 14.h,
                        crossAxisSpacing: 14.w,
                        // taller tiles to match vibe
                        childAspectRatio: 0.72,
                      ),
                      delegate: SliverChildBuilderDelegate((context, index) {
                        if (index < 0 || index >= cats.length) {
                          return const SizedBox();
                        }
                        final c = cats[index];
                        final title = c.title ?? 'Category';

                        return _CircleCategoryTile(
                          title: title,
                          image: c.image,
                          onTap: () => Get.to(
                            () => ProductScreen(categoryId: c.id),
                            transition: Transition.zoom,
                            duration: const Duration(milliseconds: 250),
                            curve: Curves.easeOutCubic,
                          ),
                        );
                      }, childCount: cats.length),
                    ),
                  ),

                  // "View All" row
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: EdgeInsets.fromLTRB(12.w, 0, 12.w, 16.h),
                      child: Container(
                        decoration: BoxDecoration(
                          color: const Color(0xFFF8F8F8),
                          borderRadius: BorderRadius.circular(12.r),
                          border: Border.all(
                            color: const Color(0xFFECECEC),
                            width: 1.w,
                          ),
                        ),
                        padding: EdgeInsets.symmetric(
                          horizontal: 14.w,
                          vertical: 12.h,
                        ),
                        child: Row(
                          children: [
                            Icon(
                              Icons.grid_view_rounded,
                              size: 18.sp,
                              color: green,
                            ),
                            SizedBox(width: 8.w),
                            Text(
                              "View All",
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 13.sp,
                                color: Colors.black,
                                height: 1.2,
                              ),
                            ),
                            const Spacer(),
                            Icon(
                              Icons.chevron_right,
                              color: Colors.black45,
                              size: 18.sp,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        );
      }),
    );
  }
}

// ===== Left tab item =====
class _SideTab extends StatelessWidget {
  const _SideTab({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    const green = Color(0xFF2BB24C);

    return InkWell(
      onTap: onTap,
      child: Container(
        padding: EdgeInsets.fromLTRB(12.w, 12.h, 8.w, 12.h),
        decoration: BoxDecoration(
          color: selected ? Colors.white : Colors.transparent,
          border: Border(
            left: BorderSide(
              color: selected ? green : Colors.transparent,
              width: 3.w,
            ),
          ),
        ),
        child: Text(
          label,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 11.sp, // was 12
            fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
            height: 1.25,
            color: Colors.black,
          ),
        ),
      ),
    );
  }
}

// ===== Right grid tile (circle + label) =====
class _CircleCategoryTile extends StatelessWidget {
  const _CircleCategoryTile({
    required this.title,
    required this.image,
    required this.onTap,
  });

  final String title;
  final String? image;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(12.r),
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // avatar
          ClipOval(
            child: Container(
              width: 64.w, // was 72
              height: 64.w,
              color: Colors.white,
              child: _CategoryImage(image: image, circular: true),
            ),
          ),
          SizedBox(height: 6.h),

          // fixed label area
          SizedBox(
            width: 88.w, // was 92
            height: 30.h, // was 32
            child: Center(
              child: Text(
                title,
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 10.sp, // was 11
                  fontWeight: FontWeight.w700,
                  height: 1.25,
                  color: Colors.black,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ===== Cached image with graceful loading =====
class _CategoryImage extends StatelessWidget {
  const _CategoryImage({this.image, this.circular = false});

  final String? image;
  final bool circular;

  bool _isUrl(String? s) {
    if (s == null || s.isEmpty) return false;
    return s.startsWith('http://') || s.startsWith('https://');
  }

  Map<String, String> get _headers => const {
    'User-Agent':
        'Mozilla/5.0 (Mobile; Flutter) AppleWebKit/537.36 (KHTML, like Gecko) Chrome Safari',
    'Accept': 'image/avif,image/webp,image/apng,image/*,*/*;q=0.8',
  };

  @override
  Widget build(BuildContext context) {
    final url = image?.trim();
    if (_isUrl(url)) {
      final img = CachedNetworkImage(
        imageUrl: url!,
        httpHeaders: _headers,
        fit: BoxFit.contain,
        alignment: Alignment.center,
        filterQuality: FilterQuality.high,
        fadeInDuration: const Duration(milliseconds: 150),
        placeholder: (ctx, _) => Center(
          child: SizedBox(
            width: 16.w,
            height: 16.w,
            child: const CircularProgressIndicator(strokeWidth: 2),
          ),
        ),
        errorWidget: (ctx, _, __) =>
            Icon(Icons.broken_image_outlined, color: Colors.grey, size: 20.sp),
      );
      return circular ? ClipOval(child: img) : img;
    }
    return Icon(Icons.image, color: Colors.grey, size: 20.sp);
  }
}

// ===================================================================
// SHIMMER SKELETONS FOR LOADING STATE
// ===================================================================

class _CategoryPageSkeleton extends StatelessWidget {
  const _CategoryPageSkeleton();

  @override
  Widget build(BuildContext context) {
    const sidebarBg = Color(0xFFF6F6F6);

    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // LEFT SHIMMER SIDEBAR
        Container(
          width: 110.w, // was 120
          color: sidebarBg,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(height: 8.h),
              Padding(
                padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 6.h),
                child: _ShimmerBox(height: 12.h, width: 60.w, radius: 4.r),
              ),
              Divider(height: 1.h),
              Expanded(
                child: ListView.builder(
                  padding: EdgeInsets.symmetric(vertical: 4.h, horizontal: 0),
                  itemCount: 6,
                  itemBuilder: (_, i) {
                    final bool isSel = i == 0;
                    return Container(
                      color: isSel ? Colors.white : Colors.transparent,
                      padding: EdgeInsets.fromLTRB(12.w, 12.h, 8.w, 12.h),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: _ShimmerBox(
                              height: 12.h,
                              width: 80.w,
                              radius: 4.r,
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),

        // RIGHT SHIMMER CONTENT
        Expanded(
          child: CustomScrollView(
            slivers: [
              // "Picks for You" title shimmer
              SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.fromLTRB(12.w, 10.h, 12.w, 6.h),
                  child: _ShimmerBox(height: 16.h, width: 120.w, radius: 4.r),
                ),
              ),

              // grid shimmer
              SliverPadding(
                padding: EdgeInsets.fromLTRB(10.w, 6.h, 10.w, 20.h),
                sliver: SliverGrid(
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 3,
                    mainAxisSpacing: 14.h,
                    crossAxisSpacing: 14.w,
                    childAspectRatio: 0.72,
                  ),
                  delegate: SliverChildBuilderDelegate((context, index) {
                    // 9 placeholders
                    if (index >= 9) return const SizedBox();
                    return const _CircleCategoryTileSkeleton();
                  }, childCount: 9),
                ),
              ),

              // "View All" card shimmer
              SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.fromLTRB(12.w, 0, 12.w, 16.h),
                  child: const _ViewAllSkeleton(),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

// shimmer circular tile (avatar + text lines)
class _CircleCategoryTileSkeleton extends StatelessWidget {
  const _CircleCategoryTileSkeleton();

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _ShimmerCircle(size: 64.w), // was 72
        SizedBox(height: 6.h),
        SizedBox(
          width: 88.w,
          height: 30.h,
          child: Center(
            child: _ShimmerBox(height: 10.h, width: 60.w, radius: 4.r),
          ),
        ),
      ],
    );
  }
}

// shimmer for the "View All" row card
class _ViewAllSkeleton extends StatelessWidget {
  const _ViewAllSkeleton();

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFFF8F8F8),
        borderRadius: BorderRadius.circular(12.r),
        border: Border.all(color: const Color(0xFFECECEC), width: 1.w),
      ),
      padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 12.h),
      child: Row(
        children: [
          _ShimmerCircle(size: 20.w),
          SizedBox(width: 8.w),
          _ShimmerBox(height: 12.h, width: 70.w, radius: 4.r),
          const Spacer(),
          _ShimmerBox(height: 12.h, width: 12.w, radius: 4.r),
        ],
      ),
    );
  }
}

// generic shimmer rectangle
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

// generic shimmer circle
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
