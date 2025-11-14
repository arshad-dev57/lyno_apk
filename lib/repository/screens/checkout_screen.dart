import 'package:ecommerc_ui_kit/controller/order_controller.dart';
import 'package:ecommerc_ui_kit/models/cart_model.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

class CheckoutScreen extends StatefulWidget {
  final CartModel cart; // poori cart (UI ke liye)
  const CheckoutScreen({super.key, required this.cart});

  @override
  State<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends State<CheckoutScreen> {
  final OrderController orderCtrl = Get.put(OrderController());

  final nameCtrl = TextEditingController(text: 'John Doe');
  final phoneCtrl = TextEditingController(text: '03001234567');
  final line1Ctrl = TextEditingController(text: 'House #188, New Karachi 5');
  final line2Ctrl = TextEditingController(text: '');
  final cityCtrl = TextEditingController(text: 'Karachi');
  final stateCtrl = TextEditingController(text: 'Sindh');
  final postalCtrl = TextEditingController(text: '75850');
  final TextEditingController _voucher = TextEditingController();

  bool useWallet = false;

  final num deliveryFee = 12;
  final num serviceFee = 8;

  static const green = Colors.black87;
  static const softBg = Color(0xFFF5F7F6);
  static const cardBg = Colors.white;

  String money(num v) => "\$ ${v.toStringAsFixed(0)}";

  @override
  void dispose() {
    nameCtrl.dispose();
    phoneCtrl.dispose();
    line1Ctrl.dispose();
    line2Ctrl.dispose();
    cityCtrl.dispose();
    stateCtrl.dispose();
    postalCtrl.dispose();
    _voucher.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cart = widget.cart;

    final itemsTotal = cart.items.fold<num>(
      0,
      (s, it) => s + (it.price * it.quantity),
    );

    final walletCut = useWallet ? 0 : 0;
    final total = itemsTotal + deliveryFee + serviceFee - walletCut;

    return Scaffold(
      backgroundColor: softBg,
      appBar: AppBar(
        elevation: 0,
        backgroundColor: softBg,
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: Colors.black87, size: 20.sp),
          onPressed: Get.back,
        ),
        title: Text(
          "Checkout",
          style: TextStyle(
            color: Colors.black,
            fontWeight: FontWeight.w700,
            fontSize: 15.sp,
            height: 1.2,
          ),
        ),
      ),
      body: Stack(
        children: [
          SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(12.w, 6.h, 12.w, 110.h),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _noticeBanner(),

                SizedBox(height: 10.h),

                // ---------- Address Card ----------
                _card(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _sectionHeader("Address"),
                      SizedBox(height: 10.h),
                      _text("Full name", nameCtrl),
                      _text("Phone", phoneCtrl, keyboard: TextInputType.phone),
                      _text("Address line 1", line1Ctrl),
                      _text("Address line 2 (optional)", line2Ctrl),
                      Row(
                        children: [
                          Expanded(child: _text("City", cityCtrl)),
                          SizedBox(width: 10.w),
                          Expanded(child: _text("State", stateCtrl)),
                        ],
                      ),
                      _text(
                        "Postal Code",
                        postalCtrl,
                        keyboard: TextInputType.number,
                      ),
                    ],
                  ),
                ),

                SizedBox(height: 12.h),

                // ---------- Payment ----------
                _card(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _sectionHeader("Payment Method"),
                      SizedBox(height: 8.h),
                      _chipRow(
                        "Cash on Delivery",
                        icon: Icons.radio_button_checked,
                      ),
                    ],
                  ),
                ),

                SizedBox(height: 12.h),

                // ---------- Voucher ----------
                _card(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _sectionHeader("Voucher Code"),
                      SizedBox(height: 10.h),
                      Row(
                        children: [
                          Expanded(
                            child: Container(
                              height: 42.h, // was 44
                              decoration: _fieldDeco(),
                              padding: EdgeInsets.symmetric(horizontal: 12.w),
                              alignment: Alignment.center,
                              child: TextField(
                                controller: _voucher,
                                style: TextStyle(fontSize: 13.sp, height: 1.25),
                                decoration: InputDecoration(
                                  hintText: "Enter Code Here",
                                  hintStyle: TextStyle(
                                    fontSize: 13.sp,
                                    color: Colors.black45,
                                  ),
                                  border: InputBorder.none,
                                ),
                              ),
                            ),
                          ),
                          SizedBox(width: 10.w),
                          SizedBox(
                            height: 42.h,
                            child: ElevatedButton(
                              onPressed: () {},
                              style: ElevatedButton.styleFrom(
                                backgroundColor: green,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10.r),
                                ),
                                padding: EdgeInsets.symmetric(
                                  horizontal: 14.w,
                                  vertical: 8.h,
                                ),
                              ),
                              child: Text(
                                "Apply",
                                style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 13.sp,
                                  height: 1.2,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                SizedBox(height: 12.h),

                // ---------- Items ----------
                _card(
                  padding: EdgeInsets.zero,
                  child: Theme(
                    data: Theme.of(context).copyWith(
                      dividerColor: Colors.transparent,
                      splashColor: Colors.transparent,
                      hoverColor: Colors.transparent,
                    ),
                    child: ExpansionTile(
                      initiallyExpanded: true,
                      tilePadding: EdgeInsets.symmetric(horizontal: 14.w),
                      childrenPadding: EdgeInsets.fromLTRB(14.w, 0, 14.w, 12.h),
                      title: Row(
                        children: [
                          Text(
                            "LYNO",
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 14.sp,
                              height: 1.2,
                              color: Colors.black.withOpacity(.9),
                            ),
                          ),
                          SizedBox(width: 8.w),
                          _deliveryBadge("Fast Delivery"),
                        ],
                      ),
                      children: [
                        ...cart.items.map(
                          (it) => _itemRow(
                            image: it.image ?? "",
                            title: it.name,
                            mrp: null,
                            price: it.price,
                            qty: it.quantity,
                            currency: cart.currency,
                          ),
                        ),
                        SizedBox(height: 6.h),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            Text(
                              "Total item price: ",
                              style: TextStyle(
                                fontWeight: FontWeight.w600,
                                fontSize: 13.sp,
                                color: Colors.black54,
                                height: 1.2,
                              ),
                            ),
                            Text(
                              money(itemsTotal),
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 14.sp,
                                height: 1.2,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),

                SizedBox(height: 12.h),

                // ---------- Summary ----------
                _card(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        "Order Summary",
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 15.sp, // was 16
                          height: 1.25,
                        ),
                      ),
                      SizedBox(height: 12.h),
                      _kv("Item(s) Total", money(itemsTotal)),
                      _kv(
                        "Delivery Fee",
                        money(deliveryFee),
                        icon: Icons.info_outline,
                      ),
                      _kv("Service Fee", money(serviceFee)),
                      SizedBox(height: 6.h),
                      Row(
                        children: [
                          Text(
                            "Wallet",
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              color: Colors.black54,
                              fontSize: 13.sp,
                              height: 1.2,
                            ),
                          ),
                          const Spacer(),
                          Switch(
                            value: useWallet,
                            onChanged: (v) => setState(() => useWallet = v),
                            activeColor: green,
                          ),
                          Text(
                            "-${money(walletCut)}",
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: 13.sp,
                              color: Colors.black87,
                              height: 1.2,
                            ),
                          ),
                        ],
                      ),
                      Divider(height: 18.h),
                      _kv("Total", money(total), bold: true),
                    ],
                  ),
                ),

                SizedBox(height: 10.h),
                Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: 14.w,
                    vertical: 12.h,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFE8F5EC),
                    borderRadius: BorderRadius.circular(12.r),
                    border: Border.all(color: const Color(0xFFCCE8D8)),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.check_circle, color: green, size: 20.sp),
                      SizedBox(width: 10.w),
                      Expanded(
                        child: Text(
                          "You saved \$20 on this order",
                          style: TextStyle(
                            color: green,
                            fontWeight: FontWeight.w700,
                            fontSize: 13.sp,
                            height: 1.3,
                          ),
                        ),
                      ),
                      Icon(Icons.chevron_right, color: green, size: 20.sp),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // ---------- Place Order Button ----------
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: Container(
              decoration: BoxDecoration(
                color: Colors.white,
                boxShadow: [
                  BoxShadow(
                    blurRadius: 10.r,
                    color: const Color(0x1A000000),
                    offset: Offset(0, -4.h),
                  ),
                ],
              ),
              padding: EdgeInsets.fromLTRB(12.w, 10.h, 12.w, 12.h),
              child: SizedBox(
                height: 46.h, // was 48
                child: Obx(() {
                  final loading = orderCtrl.isPlacing.value;
                  return ElevatedButton(
                    onPressed: loading
                        ? null
                        : () async {
                            if (cart.items.isEmpty) return;

                            final first = cart.items.first;

                            final ok = await orderCtrl.placeOrder(
                              id: first.id,
                              sku: "",
                              name: first.name,
                              phone: phoneCtrl.text.trim(),
                              line1: line1Ctrl.text.trim(),
                              line2: line2Ctrl.text.trim(),
                              city: cityCtrl.text.trim(),
                              state: stateCtrl.text.trim(),
                              postalCode: postalCtrl.text.trim(),
                              image: first.image ?? '',
                              price: first.price,
                              mrp: 0,
                              quantity: first.quantity,
                              context: context,
                            );

                            if (ok) {
                              // e.g. Get.offAll(() => OrderSuccessScreen());
                            }
                          },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: green,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12.r),
                      ),
                      padding: EdgeInsets.symmetric(horizontal: 16.w),
                    ),
                    child: loading
                        ? SizedBox(
                            width: 18.w,
                            height: 18.w,
                            child: const CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : Text(
                            "Place Order   ${money(total)}",
                            style: TextStyle(
                              fontSize: 14.sp, // was 16
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                              height: 1.2,
                            ),
                          ),
                  );
                }),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ---------- small helpers ----------

  Widget _text(
    String label,
    TextEditingController c, {
    TextInputType? keyboard,
  }) {
    return Padding(
      padding: EdgeInsets.only(bottom: 10.h),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              fontWeight: FontWeight.w700,
              fontSize: 12.sp,
              height: 1.2,
            ),
          ),
          SizedBox(height: 6.h),
          Container(
            height: 42.h, // was 44
            decoration: _fieldDeco(),
            padding: EdgeInsets.symmetric(horizontal: 12.w),
            alignment: Alignment.center,
            child: TextField(
              controller: c,
              keyboardType: keyboard,
              style: TextStyle(fontSize: 13.sp, height: 1.3),
              decoration: const InputDecoration(
                border: InputBorder.none,
                hintText: '',
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _noticeBanner() {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFFE8F5EC),
        borderRadius: BorderRadius.circular(12.r),
        border: Border.all(color: const Color(0xFFCCE8D8)),
      ),
      padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 10.h),
      child: Row(
        children: [
          Text("🙌", style: TextStyle(fontSize: 16.sp)),
          SizedBox(width: 8.w),
          Expanded(
            child: Text(
              "Yay! Our service fee just dropped to \$2!",
              style: TextStyle(
                fontWeight: FontWeight.w600,
                color: green,
                fontSize: 13.sp,
                height: 1.3,
              ),
            ),
          ),
          Icon(Icons.close, color: green, size: 18.sp),
        ],
      ),
    );
  }

  BoxDecoration _fieldDeco() {
    return BoxDecoration(
      color: const Color(0xFFF1F4F2),
      borderRadius: BorderRadius.circular(10.r),
      border: Border.all(color: const Color(0xFFE1E6E3)),
    );
  }

  Widget _sectionHeader(String title, {Widget? trailing}) {
    return Row(
      children: [
        Text(
          title,
          style: TextStyle(
            fontWeight: FontWeight.w700,
            fontSize: 15.sp, // was 16
            height: 1.25,
            color: Colors.black,
          ),
        ),
        const Spacer(),
        if (trailing != null) trailing,
      ],
    );
  }

  Widget _chipRow(
    String text, {
    IconData icon = Icons.circle,
    Color dot = green,
  }) {
    return Container(
      height: 42.h, // was 44
      decoration: _fieldDeco(),
      padding: EdgeInsets.symmetric(horizontal: 12.w),
      child: Row(
        children: [
          Icon(icon, size: 14.sp, color: dot),
          SizedBox(width: 8.w),
          Expanded(
            child: Text(
              text,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontWeight: FontWeight.w600,
                fontSize: 13.sp,
                height: 1.25,
                color: Colors.black,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _deliveryBadge(String text) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 2.h),
      decoration: BoxDecoration(
        color: const Color(0xFFE8F5EC),
        borderRadius: BorderRadius.circular(8.r),
        border: Border.all(color: const Color(0xFFCCE8D8)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.pedal_bike, size: 14.sp, color: green),
          SizedBox(width: 4.w),
          Text(
            text,
            style: TextStyle(
              color: green,
              fontWeight: FontWeight.w700,
              fontSize: 12.sp,
              height: 1.2,
            ),
          ),
        ],
      ),
    );
  }

  Widget _itemRow({
    required String image,
    required String title,
    num? mrp,
    required num price,
    required int qty,
    required String currency,
  }) {
    return Container(
      margin: EdgeInsets.only(top: 10.h),
      padding: EdgeInsets.all(10.w),
      decoration: BoxDecoration(
        color: const Color(0xFFF9FBFA),
        borderRadius: BorderRadius.circular(12.r),
        border: Border.all(color: const Color(0xFFE6ECE9)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(10.r),
            child: Image.network(
              image,
              width: 60.w, // was 64
              height: 60.w,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => Container(
                width: 60.w,
                height: 60.w,
                color: const Color(0xFFECECEC),
                alignment: Alignment.center,
                child: Icon(Icons.image, color: Colors.grey, size: 22.sp),
              ),
            ),
          ),
          SizedBox(width: 12.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 13.sp,
                    height: 1.3,
                    color: Colors.black,
                  ),
                ),
                SizedBox(height: 6.h),
                Row(
                  children: [
                    if (mrp != null && mrp > price)
                      Text(
                        "\$ ${mrp.toStringAsFixed(0)}",
                        style: TextStyle(
                          fontSize: 11.sp,
                          color: Colors.black45,
                          height: 1.2,
                          decoration: TextDecoration.lineThrough,
                        ),
                      ),

                    if (mrp != null && mrp > price) SizedBox(width: 6.w),

                    Text(
                      "\$ ${price.toStringAsFixed(0)}",
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 13.sp,
                        height: 1.2,
                      ),
                    ),
                    const Spacer(),
                    Text(
                      "Qty $qty",
                      style: TextStyle(
                        color: Colors.black54,
                        fontWeight: FontWeight.w600,
                        fontSize: 12.sp,
                        height: 1.2,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          SizedBox(width: 8.w),
          Text(
            "\$ ${(price * qty).toStringAsFixed(0)}",
            style: TextStyle(
              fontWeight: FontWeight.w700,
              fontSize: 13.sp,
              height: 1.2,
              color: Colors.black,
            ),
          ),
        ],
      ),
    );
  }

  Widget _kv(String k, String v, {IconData? icon, bool bold = false}) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 6.h),
      child: Row(
        children: [
          if (icon != null) ...[
            Icon(icon, size: 16.sp, color: Colors.black45),
            SizedBox(width: 6.w),
          ],
          Text(
            k,
            style: TextStyle(
              color: Colors.black54,
              fontWeight: bold ? FontWeight.w700 : FontWeight.w600,
              fontSize: 13.sp,
              height: 1.25,
            ),
          ),
          const Spacer(),
          Text(
            v,
            style: TextStyle(
              fontWeight: bold ? FontWeight.w800 : FontWeight.w700,
              fontSize: bold ? 14.sp : 13.sp,
              height: 1.2,
              color: Colors.black,
            ),
          ),
        ],
      ),
    );
  }

  Widget _card({required Widget child, EdgeInsets? padding}) {
    return Container(
      padding: padding ?? EdgeInsets.all(14.w),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(14.r),
        boxShadow: [
          BoxShadow(
            blurRadius: 10.r, // was 12
            color: const Color(0x14000000),
            offset: Offset(0, 4.h),
          ),
        ],
      ),
      child: child,
    );
  }
}
