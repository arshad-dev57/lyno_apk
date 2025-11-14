import 'package:ecommerc_ui_kit/controller/bottom_nav_controller.dart';
import 'package:ecommerc_ui_kit/controller/productdetail_controller.dart';
import 'package:ecommerc_ui_kit/controller/recommendation_controller.dart';
import 'package:ecommerc_ui_kit/repository/screens/bottomnav/bottomnavscreen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/svg.dart';
import 'package:get/get.dart';
import 'package:ecommerc_ui_kit/controller/cart_controller.dart';
import 'package:ecommerc_ui_kit/models/product_model.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

class ProductDetailScreen extends StatefulWidget {
  final Product product;
  const ProductDetailScreen({super.key, required this.product});

  @override
  State<ProductDetailScreen> createState() => _ProductDetailScreenState();
}

class _ProductDetailScreenState extends State<ProductDetailScreen> {
  final CartController cartController = Get.find<CartController>();
  late final ProductDetailController detailC;
  late final RecommendationsController recoC;

  @override
  void initState() {
    super.initState();
    detailC = Get.put(
      ProductDetailController(widget.product),
      tag: 'detail-${widget.product.id}',
    );
    recoC = Get.put(
      RecommendationsController(),
      tag: 'reco-${widget.product.id}',
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      recoC.fetchForProduct(widget.product.id);
    });
  }

  @override
  void dispose() {
    if (Get.isRegistered<ProductDetailController>(
      tag: 'detail-${widget.product.id}',
    )) {
      Get.delete<ProductDetailController>(
        tag: 'detail-${widget.product.id}',
        force: true,
      );
    }
    if (Get.isRegistered<RecommendationsController>(
      tag: 'reco-${widget.product.id}',
    )) {
      Get.delete<RecommendationsController>(
        tag: 'reco-${widget.product.id}',
        force: true,
      );
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.product;

    final List<Object> gallery = (p.images.isNotEmpty)
        ? p.images
              .map((e) {
                try {
                  if (e is String) return e;
                  return (e as dynamic).url?.toString() ?? "";
                } catch (_) {
                  return "";
                }
              })
              .where((u) => u.toString().isNotEmpty)
              .toList()
        : (p.primaryImageUrl == null ? <String>[] : [p.primaryImageUrl!]);

    final hasDiscount = p.price.mrp > 0 && p.price.mrp > p.price.sale;
    final discountPercent =
        p.price.discountPercent ??
        (p.price.mrp > 0
            ? (100 - (p.price.sale / p.price.mrp) * 100).round()
            : 0);

    final maxQty = p.stockQty > 0 ? p.stockQty : 9999;

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        elevation: 0,
        backgroundColor: Colors.white,
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: Colors.black, size: 20.sp),
          onPressed: () => Get.back(),
        ),
        actions: [
          InkWell(
            onTap: () {},
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: 8.w),
              child: Icon(
                Icons.favorite_border,
                color: Colors.black,
                size: 20.sp,
              ),
            ),
          ),
          Obx(() {
            final cartCount = cartController.count.value;
            return AppBarCartAction(
              count: cartCount,
              onTap: () {
                if (Get.isRegistered<BottomNavController>()) {
                  final bottomC = Get.find<BottomNavController>();
                  bottomC.changeTab(1); // cart tab
                  Get.to(() => const BottomNavScreen());
                } else {
                  Get.to(() => const BottomNavScreen(initialIndex: 1));
                }
              },
            );
          }),
        ],
      ),

      body: CustomScrollView(
        slivers: [
          // ========== IMAGE GALLERY ==========
          SliverToBoxAdapter(
            child: Hero(
              tag: "prod-image-${p.id}",
              child: AspectRatio(
                aspectRatio: 1,
                child: Stack(
                  alignment: Alignment.bottomCenter,
                  children: [
                    PageView.builder(
                      itemCount: gallery.isEmpty ? 1 : gallery.length,
                      onPageChanged: (i) => detailC.setImageIndex(i),
                      itemBuilder: (_, i) {
                        final url = gallery.isEmpty ? '' : gallery[i];
                        return Padding(
                          padding: EdgeInsets.all(16.w),
                          child: (url.toString().startsWith('http'))
                              ? Image.network(
                                  url.toString(),
                                  fit: BoxFit.contain,
                                  errorBuilder: (_, __, ___) => _imgFallback(),
                                )
                              : _imgFallback(),
                        );
                      },
                    ),
                    if (gallery.length > 1)
                      Positioned(
                        bottom: 10.h,
                        child: Obx(() {
                          final active = detailC.currentImageIndex.value;
                          return Row(
                            children: List.generate(
                              gallery.length,
                              (i) => AnimatedContainer(
                                duration: const Duration(milliseconds: 220),
                                width: active == i ? 16.w : 6.w,
                                height: 6.h,
                                margin: EdgeInsets.symmetric(horizontal: 3.w),
                                decoration: BoxDecoration(
                                  color: active == i
                                      ? Colors.black87
                                      : Colors.black26,
                                  borderRadius: BorderRadius.circular(6.r),
                                ),
                              ),
                            ),
                          );
                        }),
                      ),
                  ],
                ),
              ),
            ),
          ),

          // ========== TITLE / PRICE ==========
          SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: 20.w),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Text(
                      p.title,
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 18.sp,
                        height: 1.3,
                      ),
                    ),
                  ),
                  SizedBox(width: 8.w),
                  Text(
                    "${p.price.currency} ${p.price.sale.toStringAsFixed(2)}",
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 18.sp,
                      color: Colors.grey[800],
                      height: 1.2,
                    ),
                  ),
                ],
              ),
            ),
          ),

          // ========== BRAND / STOCK ==========
          SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.fromLTRB(20.w, 6.h, 20.w, 0),
              child: Row(
                children: [
                  if ((p.brand ?? '').isNotEmpty)
                    Text(
                      p.brand!,
                      style: TextStyle(
                        color: Colors.black54,
                        fontWeight: FontWeight.w600,
                        fontSize: 13.sp,
                      ),
                    ),
                  const Spacer(),
                  if (p.inStock)
                    Row(
                      children: [
                        Icon(
                          Icons.check_circle,
                          color: Colors.grey,
                          size: 16.sp,
                        ),
                        SizedBox(width: 4.w),
                        Text(
                          p.stockQty > 0
                              ? "In stock • ${p.stockQty}"
                              : "In stock",
                          style: TextStyle(
                            color: Colors.grey,
                            fontSize: 11.sp,
                            height: 1.2,
                          ),
                        ),
                      ],
                    )
                  else
                    Row(
                      children: [
                        Icon(Icons.cancel, color: Colors.red, size: 16.sp),
                        SizedBox(width: 4.w),
                        Text(
                          "Out of stock",
                          style: TextStyle(
                            color: Colors.red,
                            fontSize: 11.sp,
                            height: 1.2,
                          ),
                        ),
                      ],
                    ),
                ],
              ),
            ),
          ),

          // ========== PRICING / DISCOUNT ==========
          SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.fromLTRB(20.w, 8.h, 20.w, 0),
              child: Row(
                children: [
                  if (hasDiscount)
                    Text(
                      "${p.price.currency} ${p.price.mrp.toStringAsFixed(0)}",
                      style: TextStyle(
                        color: Colors.black45,
                        decoration: TextDecoration.lineThrough,
                        fontSize: 13.sp,
                        height: 1.2,
                      ),
                    ),
                  if (hasDiscount) SizedBox(width: 8.w),
                  if (hasDiscount)
                    Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: 6.w,
                        vertical: 2.h,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.grey.withOpacity(.1),
                        borderRadius: BorderRadius.circular(6.r),
                      ),
                      child: Text(
                        "-$discountPercent%",
                        style: TextStyle(
                          color: Colors.green,
                          fontWeight: FontWeight.w700,
                          fontSize: 12.sp,
                          height: 1.2,
                        ),
                      ),
                    ),
                  const Spacer(),
                  if (p.price.taxPercent > 0)
                    Text(
                      "Tax: ${p.price.taxPercent.toStringAsFixed(0)}%",
                      style: TextStyle(
                        color: Colors.black54,
                        fontSize: 11.sp,
                        height: 1.2,
                      ),
                    ),
                ],
              ),
            ),
          ),

          SliverToBoxAdapter(child: SizedBox(height: 12.h)),

          // ========== DESCRIPTION ==========
          SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: 20.w),
              child: Text(
                "Description",
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 15.sp,
                  height: 1.3,
                ),
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.fromLTRB(20.w, 6.h, 20.w, 0),
              child: Text(
                (p.shortDescription?.trim().isNotEmpty ?? false)
                    ? p.shortDescription!.trim()
                    : "—",
                style: TextStyle(
                  color: Colors.black54,
                  height: 1.4,
                  fontSize: 13.sp,
                ),
              ),
            ),
          ),
          if ((p.description ?? '').trim().isNotEmpty)
            SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.fromLTRB(20.w, 8.h, 20.w, 0),
                child: Text(
                  _stripHtml(p.description!),
                  style: TextStyle(
                    color: Colors.black54,
                    height: 1.45,
                    fontSize: 13.sp,
                  ),
                ),
              ),
            ),

          if (p.tags.isNotEmpty)
            SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.fromLTRB(16.w, 10.h, 16.w, 10.h),
                child: Wrap(
                  spacing: 8.w,
                  runSpacing: 8.h,
                  children: p.tags
                      .map(
                        (t) => Chip(
                          label: Text(
                            t,
                            style: TextStyle(
                              fontSize: 11.sp,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          side: const BorderSide(color: Color(0xFFE7E7E7)),
                          backgroundColor: const Color(0xFFF8F8F8),
                        ),
                      )
                      .toList(),
                ),
              ),
            ),

          SliverToBoxAdapter(child: _RelatedProductsSection(recoC: recoC)),

          SliverToBoxAdapter(child: SizedBox(height: 70.h)),
        ],
      ),

      bottomNavigationBar: SafeArea(
        top: false,
        child: Obx(() {
          final q = detailC.qty.value;
          final total = (p.price.sale * q);
          final canClick =
              p.inStock &&
              q >= 1 &&
              q <= maxQty &&
              !cartController.isLoading.value;

          return Container(
            padding: EdgeInsets.fromLTRB(16.w, 10.h, 16.w, 12.h),
            decoration: BoxDecoration(
              color: Colors.white,
              boxShadow: [
                BoxShadow(
                  blurRadius: 8.r,
                  color: const Color(0x14000000),
                  offset: Offset(0, -4.h),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    _QtyStepperGetX(
                      value: q,
                      min: 1,
                      max: maxQty,
                      onDec: () => detailC.decQty(),
                      onInc: () => detailC.incQty(maxQty),
                    ),
                    const Spacer(),
                    Text(
                      "Total : ${total.toStringAsFixed(2)} ${p.price.currency}",
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 14.sp,
                        height: 1.2,
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 10.h),
                SizedBox(
                  width: double.infinity,
                  height: 46.h,
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.black87,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10.r),
                      ),
                      padding: EdgeInsets.symmetric(horizontal: 16.w),
                    ),
                    icon: cartController.isLoading.value
                        ? SizedBox(
                            width: 16.w,
                            height: 16.w,
                            child: const CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : Icon(
                            Icons.shopping_bag_outlined,
                            size: 18.sp,
                            color: Colors.white,
                          ),
                    label: Text(
                      cartController.isLoading.value
                          ? "Please wait..."
                          : "Add To Cart",
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 14.sp,
                        color: Colors.white,
                        height: 1.2,
                      ),
                    ),
                    onPressed: canClick
                        ? () async {
                            await cartController.addToCart(
                              context: context,
                              productId: p.id,
                              qty: q,
                            );
                          }
                        : null,
                  ),
                ),
              ],
            ),
          );
        }),
      ),
    );
  }

  Widget _imgFallback() => Container(
    color: const Color(0xFFF3F4F6),
    alignment: Alignment.center,
    child: Icon(
      Icons.image_not_supported_outlined,
      size: 70.sp,
      color: Colors.grey,
    ),
  );

  String _stripHtml(String input) =>
      input.replaceAll(RegExp(r'<[^>]*>'), '').trim();
}

class _QtyStepperGetX extends StatelessWidget {
  final int value;
  final int min;
  final int max;
  final VoidCallback onInc;
  final VoidCallback onDec;

  const _QtyStepperGetX({
    required this.value,
    required this.min,
    required this.max,
    required this.onInc,
    required this.onDec,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 40.h,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(10.r),
        border: Border.all(color: const Color(0xFFE5E7EB), width: 1.w),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: 36.w,
            height: double.infinity,
            child: IconButton(
              padding: EdgeInsets.zero,
              visualDensity: VisualDensity.compact,
              onPressed: value > min ? onDec : null,
              icon: Icon(Icons.remove, size: 18.sp),
            ),
          ),
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 8.w),
            child: Text(
              value.toString().padLeft(2, '0'),
              style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14.sp),
            ),
          ),
          SizedBox(
            width: 36.w,
            height: double.infinity,
            child: IconButton(
              padding: EdgeInsets.zero,
              visualDensity: VisualDensity.compact,
              onPressed: value < max ? onInc : null,
              icon: Icon(Icons.add, size: 18.sp),
            ),
          ),
        ],
      ),
    );
  }
}

class AppBarCartAction extends StatelessWidget {
  final int count;
  final VoidCallback? onTap;
  const AppBarCartAction({super.key, required this.count, this.onTap});

  @override
  Widget build(BuildContext context) {
    final showBadge = count > 0;
    final textCount = count > 99 ? "99+" : count.toString();

    return InkWell(
      onTap: onTap,
      child: SizedBox(
        width: 44.w,
        height: 44.w,
        child: Stack(
          clipBehavior: Clip.none,
          alignment: Alignment.center,
          children: [
            _SvgIcon('assets/images/Cart.svg', size: 28.w, color: Colors.black),
            if (showBadge)
              Positioned(
                top: 6.h,
                right: 6.w,
                child: Container(
                  padding: EdgeInsets.symmetric(horizontal: 4.w, vertical: 2.h),
                  decoration: BoxDecoration(
                    color: Colors.redAccent,
                    borderRadius: BorderRadius.circular(9.r),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.redAccent.withOpacity(0.4),
                        blurRadius: 4.r,
                        offset: Offset(0, 2.h),
                      ),
                    ],
                  ),
                  constraints: BoxConstraints(minWidth: 14.w, minHeight: 12.h),
                  child: Center(
                    child: Text(
                      textCount,
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 8.sp,
                        fontWeight: FontWeight.w700,
                        height: 1.1,
                      ),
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

class _SvgIcon extends StatelessWidget {
  final String asset;
  final double size;
  final Color? color;
  const _SvgIcon(this.asset, {this.size = 20, this.color});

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

class _RelatedProductsSection extends StatelessWidget {
  const _RelatedProductsSection({required this.recoC});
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
            padding: EdgeInsets.fromLTRB(20.w, 12.h, 20.w, 8.h),
            child: Text(
              "Related products",
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 16.sp,
                height: 1.2,
              ),
            ),
          ),
          SizedBox(
            height: 250.h,
            child: ListView.separated(
              padding: EdgeInsets.symmetric(horizontal: 16.w),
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
