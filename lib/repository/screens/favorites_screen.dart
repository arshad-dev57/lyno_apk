import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:ecommerc_ui_kit/controller/favorite_controller.dart';
import 'package:ecommerc_ui_kit/models/favotires_model.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

class FavoritesScreen extends StatefulWidget {
  FavoritesScreen({super.key});

  @override
  State<FavoritesScreen> createState() => _FavoritesScreenState();
}

class _FavoritesScreenState extends State<FavoritesScreen> {
  final FavoriteController controller = Get.put(FavoriteController());

  @override
  void initState() {
    super.initState();
    controller.fetchFavorites(context);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F5F5),
      appBar: AppBar(
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
        elevation: 0.5,
        centerTitle: false,
        title: Text(
          "My Favorites",
          style: TextStyle(
            fontSize: 14.sp, // was 16
            fontWeight: FontWeight.w700,
            color: Colors.black,
            height: 1.2,
          ),
        ),
      ),

      body: Obx(() {
        if (controller.isLoading.value) {
          return const Center(child: CircularProgressIndicator());
        }

        if (controller.error.isNotEmpty) {
          return Center(
            child: Text(
              controller.error.value,
              style: TextStyle(
                color: Colors.red,
                fontSize: 13.sp,
                fontWeight: FontWeight.w600,
              ),
              textAlign: TextAlign.center,
            ),
          );
        }

        if (controller.favorites.isEmpty) {
          return Center(
            child: Text(
              "No favorites yet ❤️",
              style: TextStyle(
                color: Colors.black54,
                fontSize: 14.sp, // was 15
                fontWeight: FontWeight.w500,
                height: 1.3,
              ),
              textAlign: TextAlign.center,
            ),
          );
        }

        final items = controller.favorites;

        return Padding(
          padding: EdgeInsets.all(12.w),
          child: GridView.builder(
            itemCount: items.length,
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2, // 2 columns
              crossAxisSpacing: 12.w,
              mainAxisSpacing: 12.h,
              childAspectRatio: 0.68,
            ),
            itemBuilder: (context, index) {
              final FavoriteProduct product = items[index];
              return _FavoriteCard(
                product: product,
                onTap: () {
                  // TODO: navigate to product detail screen
                  // you can push detail using id/slug here
                },
                onHeartTap: () {
                  controller.toggleFavorite(product.id);
                },
              );
            },
          ),
        );
      }),
    );
  }
}

class _FavoriteCard extends StatelessWidget {
  final FavoriteProduct product;
  final VoidCallback? onTap;
  final VoidCallback? onHeartTap;

  const _FavoriteCard({
    super.key,
    required this.product,
    this.onTap,
    this.onHeartTap,
  });

  @override
  Widget build(BuildContext context) {
    final hasDiscount = product.price.mrp > product.price.sale;

    return Material(
      color: Colors.white,
      elevation: 1,
      shadowColor: Colors.black.withOpacity(0.08),
      borderRadius: BorderRadius.circular(12.r),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12.r),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12.r),
            color: Colors.white,
            border: Border.all(color: Colors.black12, width: 0.5.w),
          ),
          padding: EdgeInsets.all(8.w),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ---------- IMAGE + HEART ICON ----------
              AspectRatio(
                aspectRatio: 1.2, // keeping same vibe
                child: Stack(
                  children: [
                    // product image
                    Positioned.fill(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(8.r),
                        child: Container(
                          color: const Color(0xFFF9F9F9),
                          child: product.primaryImageUrl.isNotEmpty
                              ? Image.network(
                                  product.primaryImageUrl,
                                  fit: BoxFit.contain,
                                  filterQuality: FilterQuality.high,
                                  alignment: Alignment.center,
                                  errorBuilder: (_, __, ___) => Icon(
                                    Icons.image_not_supported_outlined,
                                    color: Colors.black26,
                                    size: 32.w,
                                  ),
                                )
                              : Icon(
                                  Icons.image_not_supported_outlined,
                                  color: Colors.black26,
                                  size: 32.w,
                                ),
                        ),
                      ),
                    ),

                    // heart badge top-right
                    Positioned(
                      top: 6.h,
                      right: 6.w,
                      child: InkWell(
                        onTap: onHeartTap,
                        customBorder: const CircleBorder(),
                        child: Container(
                          height: 28.w,
                          width: 28.w,
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(20.r),
                            border: Border.all(
                              color: Colors.black26,
                              width: 1.w,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withOpacity(0.06),
                                blurRadius: 4.r,
                                offset: Offset(0, 2.h),
                              ),
                            ],
                          ),
                          child: Icon(
                            Icons.favorite_border,
                            size: 16.sp,
                            color: Colors.black87,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              SizedBox(height: 8.h),

              // ---------- TITLE ----------
              Text(
                product.title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12.5.sp, // was 13
                  fontWeight: FontWeight.w600,
                  color: Colors.black,
                  height: 1.3,
                ),
              ),

              SizedBox(height: 8.h),

              // ---------- PRICES ----------
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // MRP (strikethrough)
                  if (hasDiscount)
                    Flexible(
                      child: Text(
                        "${product.price.currency} ${product.price.mrp}",
                        style: TextStyle(
                          fontSize: 11.sp,
                          color: Colors.black45,
                          decoration: TextDecoration.lineThrough,
                          decorationThickness: 2,
                          height: 1.2,
                        ),
                      ),
                    ),

                  if (hasDiscount) SizedBox(width: 6.w),

                  // SALE price (bold)
                  Flexible(
                    child: Text(
                      "${product.price.currency} ${product.price.sale}",
                      style: TextStyle(
                        fontSize: 12.5.sp,
                        fontWeight: FontWeight.w700,
                        color: Colors.black,
                        height: 1.2,
                      ),
                    ),
                  ),
                ],
              ),

              SizedBox(height: 4.h),

              // ---------- STOCK BADGE ----------
              Row(
                mainAxisAlignment: MainAxisAlignment.start,
                children: [
                  product.inStock
                      ? Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: 6.w,
                            vertical: 2.h,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.green.withOpacity(0.08),
                            borderRadius: BorderRadius.circular(4.r),
                            border: Border.all(
                              color: Colors.green.withOpacity(0.4),
                              width: 0.5.w,
                            ),
                          ),
                          child: Text(
                            "In stock",
                            style: TextStyle(
                              fontSize: 10.sp, // was 10.5
                              fontWeight: FontWeight.w600,
                              color: Colors.green,
                              height: 1.2,
                            ),
                          ),
                        )
                      : Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: 6.w,
                            vertical: 2.h,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.red.withOpacity(0.08),
                            borderRadius: BorderRadius.circular(4.r),
                            border: Border.all(
                              color: Colors.red.withOpacity(0.4),
                              width: 0.5.w,
                            ),
                          ),
                          child: Text(
                            "Out of stock",
                            style: TextStyle(
                              fontSize: 10.sp,
                              fontWeight: FontWeight.w600,
                              color: Colors.red,
                              height: 1.2,
                            ),
                          ),
                        ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
