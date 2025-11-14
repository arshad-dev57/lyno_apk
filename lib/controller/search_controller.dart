// lib/controller/search_controller.dart
import 'dart:async';
import 'dart:convert';
import 'package:ecommerc_ui_kit/models/product_model.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

/// Query parser support (brand=, tag=, currency=, in= | price<= | discount>=)
class _Q {
  final String raw;
  final String free; // remaining free text
  final Map<String, String> kv; // brand=, tag=, currency=, in=
  final Map<String, String> op; // price<=, price>=, discount>=
  _Q(this.raw, this.free, this.kv, this.op);
}

class SearchControllerClass extends GetxController {
  // --- API base ---
  static const String baseUrl = "http://192.168.100.189:5000";
  static const String listRoute = "/api/product/get";

  // --- state ---
  final RxBool isLoading = false.obs;
  final RxString error = "".obs;

  // search state
  final RxString query = "".obs;
  final RxList<String> keywordChips = <String>[
    "AirBuds",
    "iPhone",
    "Charger",
    "Hoodie",
    "Watch",
    "Jeans",
    "Mustang",
    "Earbuds",
  ].obs;

  // data (Product model)
  final RxList<Product> all = <Product>[].obs;
  final RxList<Product> results = <Product>[].obs;

  // suggestions (typeahead) + recent searches
  final RxList<String> suggestions = <String>[].obs;
  final RxList<String> recent = <String>[].obs;
  static const _recentKey = "search_recent_keywords";

  Timer? _debounce;
  Timer? _suggDebounce;

  @override
  void onInit() {
    super.onInit();
    _loadRecent();
    fetchProducts();
    ever(query, (_) => _debouncedFilter());
  }

  @override
  void onClose() {
    _debounce?.cancel();
    _suggDebounce?.cancel();
    super.onClose();
  }

  // ===================== API calls =====================

  Future<void> fetchProducts() async {
    isLoading.value = true;
    error.value = "";
    try {
      final uri = Uri.parse("$baseUrl$listRoute");
      final resp = await http.get(uri, headers: {"Accept": "application/json"});

      if (resp.statusCode >= 200 && resp.statusCode < 300) {
        final body = jsonDecode(resp.body) as Map<String, dynamic>;
        if (body["success"] == true && body["data"] is List) {
          final List data = body["data"];
          final items = data
              .whereType<Map>() // safety
              .map((e) => Map<String, dynamic>.from(e as Map))
              .map(Product.fromJson)
              .toList();
          all.assignAll(items);
          _applyFilterNow();
        } else {
          error.value = "Invalid response format";
        }
      } else {
        error.value = "HTTP ${resp.statusCode}";
      }
    } catch (e) {
      error.value = e.toString();
    } finally {
      isLoading.value = false;
    }
  }

  /// GET /api/search/suggest?q=...&limit=12  (Node side: export.suggest)
  Future<void> getSuggestions(String q) async {
    _suggDebounce?.cancel();

    if (q.trim().length < 2) {
      suggestions.clear();
      return;
    }

    _suggDebounce = Timer(const Duration(milliseconds: 250), () async {
      try {
        final uri = Uri.parse(
          "$baseUrl/api/search/suggest?q=${Uri.encodeQueryComponent(q)}&limit=12",
        );
        final resp = await http.get(
          uri,
          headers: {"Accept": "application/json"},
        );
        if (resp.statusCode >= 200 && resp.statusCode < 300) {
          final body = jsonDecode(resp.body) as Map<String, dynamic>;
          if (body["success"] == true && body["data"] is List) {
            suggestions.assignAll(
              (body["data"] as List).map((e) => e.toString()),
            );
          } else {
            suggestions.clear();
          }
        } else {
          suggestions.clear();
        }
      } catch (_) {
        suggestions.clear();
      }
    });
  }

  // ===================== Recent searches (SharedPreferences) =====================

  Future<void> _loadRecent() async {
    final sp = await SharedPreferences.getInstance();
    final list = sp.getStringList(_recentKey) ?? <String>[];
    recent.assignAll(list);
  }

  Future<void> addRecent(String k) async {
    final s = k.trim();
    if (s.isEmpty) return;
    final sp = await SharedPreferences.getInstance();
    final set = <String>{...recent};
    // Move to front if exists
    set.remove(s);
    final updated = [s, ...set].take(15).toList(); // keep max 15
    recent.assignAll(updated);
    await sp.setStringList(_recentKey, updated);
  }

  Future<void> removeRecent(String k) async {
    final sp = await SharedPreferences.getInstance();
    final updated = [...recent]..remove(k);
    recent.assignAll(updated);
    await sp.setStringList(_recentKey, updated);
  }

  Future<void> clearAllRecent() async {
    final sp = await SharedPreferences.getInstance();
    recent.clear();
    await sp.remove(_recentKey);
  }

  // ===================== Public helpers for screen =====================

  void setQuery(String q) => query.value = q;
  void applyChip(String text) => query.value = text;
  void clearSuggestions() => suggestions.clear();
  void applyNow() => _applyFilterNow();

  // ===================== Local filtering =====================

  void _debouncedFilter() {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 450), _applyFilterNow);
  }

  String _s(Object? v) => (v ?? '').toString();
  String _lower(Object? v) => _s(v).toLowerCase();
  num _n(Object? v) {
    if (v is num) return v;
    return num.tryParse('${v ?? ''}') ?? 0;
  }

  bool _numOk(num value, String opKey, String rhs) {
    final v = num.tryParse(rhs) ?? 0;
    if (opKey.endsWith('<=')) return value <= v;
    if (opKey.endsWith('>=')) return value >= v;
    if (opKey.endsWith('<')) return value < v;
    if (opKey.endsWith('>')) return value > v;
    if (opKey.endsWith('=')) return value == v;
    return true;
  }

  _Q _parseQuery(String q) {
    final parts = q.split(RegExp(r'\s+')).where((t) => t.isNotEmpty).toList();
    final kv = <String, String>{};
    final op = <String, String>{};
    final free = <String>[];

    final opRe = RegExp(
      r'^(price|discount)\s*(<=|>=|<|>|=)\s*([0-9]+(?:\.[0-9]+)?)$',
      caseSensitive: false,
    );

    for (var p in parts) {
      p = p.replaceAll(' ', '');

      final m = opRe.firstMatch(p);
      if (m != null) {
        final field = m.group(1)!.toLowerCase(); // price|discount
        final optr = m.group(2)!;
        final value = m.group(3)!;
        op['$field$optr'] = value;
        continue;
      }

      final kvm = RegExp(
        r'^(brand|tag|currency|in)=(.+)$',
        caseSensitive: false,
      ).firstMatch(p);

      if (kvm != null) {
        kv[kvm.group(1)!.toLowerCase()] = kvm.group(2)!.toLowerCase();
        continue;
      }

      free.add(p);
    }

    return _Q(q, free.join(' ').trim(), kv, op);
  }

  void _applyFilterNow() {
    final raw = query.value.trim();
    if (raw.isEmpty) {
      results.assignAll(all);
      return;
    }

    final q = _parseQuery(raw.toLowerCase());

    bool matches(Product p) {
      final title = _lower(p.title);
      final brand = _lower(p.brand);
      final slug = _lower(p.slug);
      final shortDesc = _lower(p.shortDescription);
      final tagsJoined = p.tags.map(_lower).join(' ');

      final imgsAlt = p.images.map((im) => _lower(im.alt)).join(' ');
      final currency = _lower(p.price.currency);
      final sale = _n(p.price.sale);
      final mrp = _n(p.price.mrp);
      final stockQty = _n(p.stockQty);
      final inStock = p.inStock;
      bool freeOk = true;
      if (q.free.isNotEmpty) {
        final hay =
            '$title $brand $slug $shortDesc $tagsJoined $imgsAlt '
            '$currency ${sale.toString()} ${mrp.toString()} '
            '${stockQty.toString()} ${inStock ? "in stock" : "out of stock"}';
        freeOk = hay.contains(q.free);
      }

      // key=value
      bool kvOk = true;
      if (q.kv.containsKey('brand')) {
        kvOk = kvOk && brand.contains(q.kv['brand']!);
      }
      if (q.kv.containsKey('tag')) {
        kvOk = kvOk && tagsJoined.contains(q.kv['tag']!);
      }
      if (q.kv.containsKey('currency')) {
        kvOk = kvOk && currency.contains(q.kv['currency']!);
      }
      if (q.kv.containsKey('in')) {
        final v = q.kv['in']!;
        if (v == 'stock' || v == 'instock') kvOk = kvOk && inStock;
        if (v == 'out' || v == 'outofstock') kvOk = kvOk && !inStock;
      }

      // numeric ops
      bool opOk = true;
      for (final e in q.op.entries) {
        final key = e.key; // "price<=" | "discount>="
        final rhs = e.value;
        if (key.startsWith('price')) {
          opOk = opOk && _numOk(sale, key, rhs);
        } else if (key.startsWith('discount')) {
          final disc = _n(p.price.discountPercent);
          opOk = opOk && _numOk(disc, key, rhs);
        }
        if (!opOk) break;
      }

      return freeOk && kvOk && opOk;
    }

    final filtered = all.where(matches).toList();
    results.assignAll(filtered);
  }

  // UI helpers for list tiles/cards
  String titleOf(Product p) => p.title;

  String priceOf(Product p) {
    final sale = p.price.sale;
    final cur = p.price.currency;
    if (sale == 0) return "";
    return "$cur $sale";
  }

  String imageOf(Product p) => p.primaryImageUrl ?? "";
}
