import 'package:ecommerc_ui_kit/controller/my_order_controller.dart';
import 'package:ecommerc_ui_kit/models/myorder_model.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class MyOrdersPage extends StatelessWidget {
  const MyOrdersPage({super.key});

  @override
  Widget build(BuildContext context) {
    final c = Get.put(MyOrdersController());
    c.fetchMyOrders(context);

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        elevation: 0,
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.chevron_left, color: Colors.black),
          onPressed: () => Navigator.maybePop(context),
        ),
        title: const Text(
          'MY ORDERS',
          style: TextStyle(
            color: Colors.black,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.6,
            fontSize: 14,
          ),
        ),
      ),
      body: Obx(() {
        if (c.isLoading.value) {
          return const Center(
            child: CircularProgressIndicator(color: Colors.black),
          );
        }

        return RefreshIndicator(
          color: Colors.black,
          onRefresh: () => c.fetchMyOrders(context),
          child: c.orders.isEmpty
              ? ListView(
                  children: const [
                    SizedBox(height: 48),
                    _EmptyState(),
                    SizedBox(height: 48),
                  ],
                )
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                  itemCount: c.orders.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 12),
                  itemBuilder: (_, i) => _OrderCard(order: c.orders[i]),
                ),
        );
      }),
    );
  }
}

class _OrderCard extends StatelessWidget {
  const _OrderCard({required this.order});
  final MyOrder order;

  @override
  Widget build(BuildContext context) {
    final dt = order.createdAt;
    final date =
        "${_pad2(dt.day)}-${_pad2(dt.month)}-${dt.year}  ${_pad2(dt.hour)}:${_pad2(dt.minute)}";
    final first3 = order.items.take(3).toList();

    return InkWell(
      onTap: () {
        // TODO: Navigate to order detail (if you have a page)
      },
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          border: Border.all(color: const Color(0xFFEDEDED)),
          borderRadius: BorderRadius.circular(10),
        ),
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Row 1: OrderNo + Date + Status
            Row(
              children: [
                Expanded(
                  child: Text(
                    order.orderNo,
                    style: const TextStyle(
                      color: Colors.black,
                      fontWeight: FontWeight.w700,
                      fontSize: 14,
                      letterSpacing: 0.2,
                    ),
                  ),
                ),
                _StatusChip(status: order.status),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              date,
              style: const TextStyle(color: Color(0xFF777777), fontSize: 12),
            ),

            const SizedBox(height: 12),
            const Divider(height: 1, color: Color(0xFFEDEDED)),

            // Row 2: Items preview
            const SizedBox(height: 12),
            Row(
              children: [
                if (first3.isEmpty)
                  const Expanded(
                    child: Text(
                      "No items",
                      style: TextStyle(color: Colors.black, fontSize: 13),
                    ),
                  )
                else
                  Expanded(
                    child: Row(
                      children: [
                        for (int i = 0; i < first3.length; i++)
                          Padding(
                            padding: EdgeInsets.only(
                              right: i == first3.length - 1 ? 0 : 8,
                            ),
                            child: _ItemThumb(item: first3[i]),
                          ),
                        if (order.items.length > 3)
                          Padding(
                            padding: const EdgeInsets.only(left: 8),
                            child: Text(
                              "+${order.items.length - 3} more",
                              style: const TextStyle(
                                color: Colors.black54,
                                fontSize: 12,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                const Icon(
                  Icons.chevron_right,
                  size: 18,
                  color: Color(0xFF9B9B9B),
                ),
              ],
            ),

            const SizedBox(height: 12),
            const Divider(height: 1, color: Color(0xFFEDEDED)),

            // Row 3: Total
            const SizedBox(height: 12),
            Row(
              children: [
                const Text(
                  "Total",
                  style: TextStyle(color: Colors.black87, fontSize: 13),
                ),
                const Spacer(),
                Text(
                  _money(order.currency, order.grandTotal),
                  style: const TextStyle(
                    color: Colors.black,
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/* ====== Status Chip (mono) ====== */
class _StatusChip extends StatelessWidget {
  const _StatusChip({required this.status});
  final String status;

  @override
  Widget build(BuildContext context) {
    final String label = status.isEmpty
        ? '—'
        : status[0].toUpperCase() + status.substring(1);
    // subtle monochrome styles per status
    Color fg = Colors.black;
    Color bg = const Color(0xFFF2F2F2);
    if (status == 'pending') {
      fg = Colors.black87;
      bg = const Color(0xFFF3F3F3);
    } else if (status == 'delivered') {
      fg = Colors.black;
      bg = const Color(0xFFEDEDED);
    } else if (status == 'cancelled' ||
        status == 'returned' ||
        status == 'failed') {
      fg = Colors.black;
      bg = const Color(0xFFEAEAEA);
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFE0E0E0)),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: fg,
          fontWeight: FontWeight.w600,
          fontSize: 11,
          letterSpacing: 0.2,
        ),
      ),
    );
  }
}

/* ====== Item mini-thumb ====== */
class _ItemThumb extends StatelessWidget {
  const _ItemThumb({required this.item});
  final OrderItem item;

  @override
  Widget build(BuildContext context) {
    final img = item.image;
    return ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: Container(
        height: 50,
        width: 50,
        color: const Color(0xFFF6F6F6),
        child: img.isNotEmpty
            ? Image.network(img, fit: BoxFit.cover)
            : const Icon(Icons.image_outlined, color: Colors.black45, size: 20),
      ),
    );
  }
}

/* ====== Empty state ====== */
class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) {
    return Column(
      children: const [
        Icon(Icons.shopping_bag_outlined, size: 56, color: Colors.black26),
        SizedBox(height: 12),
        Text(
          "No orders yet",
          style: TextStyle(
            color: Colors.black87,
            fontWeight: FontWeight.w600,
            fontSize: 16,
          ),
        ),
        SizedBox(height: 6),
        Text(
          "You haven’t placed any orders.",
          style: TextStyle(color: Colors.black54, fontSize: 13),
        ),
      ],
    );
  }
}

/* ====== helpers ====== */
String _money(String currency, num amount) {
  // purely text (no symbol) to keep monochrome + simple
  return "$currency ${amount.toStringAsFixed(0)}";
}

String _pad2(int n) => n.toString().padLeft(2, '0');
