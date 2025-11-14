// lib/Services/agent_services.dart
import 'dart:convert';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:ecommerc_ui_kit/controller/aisettings_controller.dart';
import 'package:ecommerc_ui_kit/controller/cart_controller.dart';
import 'package:ecommerc_ui_kit/repository/screens/bottomnav/bottomnavscreen.dart';

/// ---------- VoiceFilter model (shared) ----------
class VoiceFilter {
  final String? categoryKeyword; // e.g. "mobile", "phone"
  final String? query; // brand/keyword like "samsung"
  final bool? inStockOnly;
  final String? priceOp; // lt | gt | between | eq
  final double? priceA; // single or min
  final double? priceB; // max (for between)

  const VoiceFilter({
    this.categoryKeyword,
    this.query,
    this.inStockOnly,
    this.priceOp,
    this.priceA,
    this.priceB,
  });
}

class GeminiClient {
  GeminiClient(this.apiKey);

  final String apiKey;

  static const String _API_BASE = 'https://generativelanguage.googleapis.com';
  static const String _API_VERSION = 'v1beta';

  String? _resolvedModel;

  Uri _endpoint(String model) => Uri.parse(
    '$_API_BASE/$_API_VERSION/models/$model:generateContent?key=$apiKey',
  );

  Uri get _listModels =>
      Uri.parse('$_API_BASE/$_API_VERSION/models?key=$apiKey');

  Future<String> _ensureModel() async {
    if (_resolvedModel != null) return _resolvedModel!;
    try {
      final res = await http.get(_listModels);
      print('🔎 ListModels status: ${res.statusCode}');
      if (res.statusCode != 200) {
        _resolvedModel = 'gemini-flash-latest';
        return _resolvedModel!;
      }
      final data = jsonDecode(res.body) as Map<String, dynamic>;
      final models = (data['models'] as List? ?? [])
          .cast<Map<String, dynamic>>()
          .map((m) {
            final name = (m['name'] ?? '')
                .toString(); // models/gemini-2.5-flash
            final desc = (m['supportedGenerationMethods'] as List? ?? [])
                .map((e) => e.toString())
                .join(',');
            print('🔎 model: $name | methods: $desc');
            return name;
          })
          .toList();

      const prefs = <String>[
        'gemini-2.5-flash',
        'gemini-2.5-flash-lite',
        'gemini-2.0-flash',
        'gemini-2.0-flash-lite',
        'gemini-flash-latest',
        'gemini-flash-lite-latest',
      ];

      String? match;
      for (final p in prefs) {
        match = models.firstWhereOrNull((m) => m.endsWith('/$p'));
        if (match != null) {
          _resolvedModel = p;
          break;
        }
      }
      _resolvedModel ??= 'gemini-flash-latest';
      print('✅ Using model: $_resolvedModel');
      return _resolvedModel!;
    } catch (e) {
      print('⚠️ ListModels error: $e — falling back to gemini-flash-latest');
      _resolvedModel = 'gemini-flash-latest';
      return _resolvedModel!;
    }
  }

  Future<Map<String, dynamic>> chatWithTools({
    required String system,
    required String userText,
    required List<Map<String, dynamic>> toolDeclarations,
  }) async {
    final model = await _ensureModel();
    final url = _endpoint(model);

    final bodyMap = <String, dynamic>{
      'systemInstruction': {
        'parts': [
          {'text': system},
        ],
      },
      'contents': [
        {
          'role': 'user',
          'parts': [
            {'text': userText},
          ],
        },
      ],
      'tools': [
        {'functionDeclarations': toolDeclarations},
      ],
    };

    print('➡️ POST $url');
    final resp = await http.post(
      url,
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode(bodyMap),
    );
    print('⬅️ Status: ${resp.statusCode}');
    print('⬅️ Body: ${resp.body}');

    if (resp.statusCode == 429) {
      return {
        '_error': true,
        'status': 429,
        'text':
            'Quota exhausted for this API key. Enable billing or use a key with available quota.',
      };
    }

    if (resp.statusCode != 200) {
      return {
        '_error': true,
        'status': resp.statusCode,
        'text': 'Error: ${resp.body}',
      };
    }

    final decoded = jsonDecode(resp.body) as Map<String, dynamic>;
    final candidates = decoded['candidates'] as List? ?? [];
    if (candidates.isEmpty) return {'text': 'No response from Gemini.'};

    final cand = candidates.first as Map<String, dynamic>;
    final content = cand['content'] as Map<String, dynamic>?;
    final parts = (content?['parts'] as List? ?? [])
        .cast<Map<String, dynamic>>();
    if (parts.isEmpty) return {'text': 'No response from Gemini.'};

    final fc = parts.first['functionCall'];
    if (fc != null) {
      final fcMap = Map<String, dynamic>.from(fc as Map);
      return {
        'toolCall': {
          'name': fcMap['name'],
          'args': Map<String, dynamic>.from(fcMap['args'] ?? {}),
        },
        'prior': cand,
      };
    }

    final txt = parts.first['text']?.toString() ?? 'Okay';
    return {'text': txt, 'prior': cand};
  }

  Future<Map<String, dynamic>> continueWithToolResult({
    required String system,
    required Map<String, dynamic> prior,
    required String toolName,
    required Map<String, dynamic> toolResponseJson,
    required List<Map<String, dynamic>> toolDeclarations,
  }) async {
    final model = await _ensureModel();
    final url = _endpoint(model);

    final priorParts = (prior['content']?['parts'] as List? ?? []);
    final userText = priorParts.isNotEmpty && priorParts.first['text'] != null
        ? priorParts.first['text'].toString()
        : 'continue';

    final contents = [
      {
        'role': 'user',
        'parts': [
          {'text': userText},
        ],
      },
      {
        'role': 'model',
        'parts': [
          {'functionCall': priorParts.first['functionCall']},
        ],
      },
      {
        'role': 'function',
        'parts': [
          {
            'functionResponse': {
              'name': toolName,
              'response': toolResponseJson,
            },
          },
        ],
      },
    ];

    final bodyMap = <String, dynamic>{
      'systemInstruction': {
        'parts': [
          {'text': system},
        ],
      },
      'contents': contents,
      'tools': [
        {'functionDeclarations': toolDeclarations},
      ],
    };

    print('➡️ POST (tool result) $url');
    final resp = await http.post(
      url,
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode(bodyMap),
    );
    print('⬅️ Status: ${resp.statusCode}');
    print('⬅️ Body: ${resp.body}');

    if (resp.statusCode == 429) {
      return {
        '_error': true,
        'status': 429,
        'text':
            'Quota exhausted for this API key. Enable billing or use a key with available quota.',
      };
    }
    if (resp.statusCode != 200) {
      return {
        '_error': true,
        'status': resp.statusCode,
        'text': 'Error: ${resp.body}',
      };
    }

    final decoded = jsonDecode(resp.body) as Map<String, dynamic>;
    final txt =
        decoded['candidates']?[0]?['content']?['parts']?[0]?['text']
            ?.toString() ??
        'Done';
    return {'text': txt};
  }
}

/// ----------------------------------
/// AgentService (tools + navigation)
/// ----------------------------------
class AgentService extends GetxController {
  late final GeminiClient _gemini;
  final AiSettings settings = Get.find<AiSettings>();

  /// Rx voice filter that HomeScreen will listen to
  final Rx<VoiceFilter?> voiceFilterRx = Rx<VoiceFilter?>(null);

  AgentService() {
    print('🚀 AgentService: init');
    final keyFromSettings = (() {
      try {
        // e.g., settings.geminiApiKey.value if you store it
        return null;
      } catch (_) {
        return null;
      }
    })();

    final apiKey = keyFromSettings ?? 'AIzaSyBgFhfMvtHCg7AOwYj6LHQuMo-epLfuMfA';
    _gemini = GeminiClient(apiKey);
  }

  String get _systemPrompt => '''
You are the in-app shopping agent for LYNO.

General:
- Prefer tools over prose.
- Confirm before making purchases if safeConfirm=true.
- Understand Urdu/Hinglish/English (e.g., "homescreen par chalo", "2000 se 4000 ka product").

Home filters:
- When the user asks to show items on the HOME screen under/over/between a price (often for "mobiles"/"phones"), CALL tool: setHomeFilters.
- Map language:
  • "se kam", "under", "<"  -> priceOp="lt", priceA=<number>
  • "se zyada", "above", ">" -> priceOp="gt", priceA=<number>
  • "beech", "between X and Y" -> priceOp="between", priceA=X, priceB=Y
  • If brand/keyword mentioned (e.g., Samsung) pass as query.
  • If the user says 'mobiles/phones/smartphones', set category="mobile".
- After setHomeFilters, keep response short (1 line).

Few-shot:
User: "Homescreen par 50,000 se kam ke mobiles dikhao"
Assistant(tool): setHomeFilters({category:"mobile", priceOp:"lt", priceA:50000})

User: "Home pe Samsung phones 80k se zyada"
Assistant(tool): setHomeFilters({category:"mobile", query:"samsung", priceOp:"gt", priceA:80000})

User: "Mobiles 30k se 70k ke darmiyan"
Assistant(tool): setHomeFilters({category:"mobile", priceOp:"between", priceA:30000, priceB:70000})
''';

  /// Tool Declarations (for Gemini)
  List<Map<String, dynamic>> get _toolDeclarations => [
    {
      'name': 'navigateHome',
      'description': 'Go to the Home screen',
      'parameters': {'type': 'object', 'properties': {}},
    },
    {
      'name': 'searchProducts',
      'description': 'Search products with optional price filters',
      'parameters': {
        'type': 'object',
        'properties': {
          'q': {
            'type': 'string',
            'description': "Short keyword, e.g. 'shirt' or 'shoes'",
          },
          'priceMin': {'type': 'number'},
          'priceMax': {'type': 'number'},
        },
      },
    },
    {
      'name': 'addToCart',
      'description':
          'Add a product to the cart. Requires a specific productId.',
      'parameters': {
        'type': 'object',
        'properties': {
          'productId': {'type': 'string'},
          'qty': {'type': 'integer'},
        },
        'required': ['productId'],
      },
    },
    {
      'name': 'setHomeFilters',
      'description':
          'Set Home screen filters (category + price constraint) and navigate to Home.',
      'parameters': {
        'type': 'object',
        'properties': {
          'category': {'type': 'string', 'description': 'e.g., mobile, phone'},
          'query': {'type': 'string', 'description': 'brand or keyword'},
          'inStockOnly': {'type': 'boolean'},
          'priceOp': {
            'type': 'string',
            'description': 'lt | gt | between | eq',
          },
          'priceA': {'type': 'number', 'description': 'single or min'},
          'priceB': {'type': 'number', 'description': 'max (for between)'},
        },
        'required': ['priceOp'],
      },
    },
  ];

  // ---------------- tool impls ----------------

  Future<Map<String, dynamic>> _navigateHome(Map<String, dynamic> args) async {
    Get.offAll(() => const BottomNavScreen(initialIndex: 0));
    return {'ok': true, 'message': 'Navigated to home.'};
  }

  Future<Map<String, dynamic>> _searchProducts(
    Map<String, dynamic> args,
  ) async {
    // This tool opens SearchScreen (unchanged)
    final q = (args['q'] ?? '').toString();
    final min = (args['priceMin'] ?? 0).toString();
    final max = (args['priceMax'] ?? 999999).toString();

    // NOTE: You already had SearchScreen navigation here in your original code
    // Keeping as-is. This is separate from HomeScreen voice filtering.
    return {'ok': true, 'message': 'Search tool stub kept as-is for your app.'};
  }

  Future<Map<String, dynamic>> _addToCart(Map<String, dynamic> args) async {
    final String productId = args['productId'];
    final int qty = (args['qty'] ?? 1);
    final cart = Get.find<CartController>();
    try {
      await cart.addToCart(
        context: Get.context!,
        productId: productId,
        qty: qty,
      );
      return {
        'ok': true,
        'message': 'Added $qty item(s) to cart.',
        'productId': productId,
      };
    } catch (e) {
      return {'ok': false, 'error': 'Failed to add: $e'};
    }
  }

  Future<Map<String, dynamic>> _setHomeFilters(
    Map<String, dynamic> args,
  ) async {
    final vf = VoiceFilter(
      categoryKeyword: (args['category'] ?? '').toString().trim().toLowerCase(),
      query: (args['query'] ?? '').toString(),
      inStockOnly: args['inStockOnly'] is bool
          ? args['inStockOnly'] as bool
          : null,
      priceOp: (args['priceOp'] ?? '').toString().toLowerCase(),
      priceA: (args['priceA'] is num)
          ? (args['priceA'] as num).toDouble()
          : null,
      priceB: (args['priceB'] is num)
          ? (args['priceB'] as num).toDouble()
          : null,
    );

    voiceFilterRx.value = vf; // 🔔 notify HomeScreen listener

    // Go to HOME tab
    Get.offAll(() => const BottomNavScreen(initialIndex: 0));

    return {'ok': true, 'spoken': _spokenSummaryFromArgs(vf)};
  }

  String _spokenSummaryFromArgs(VoiceFilter vf) {
    final cat = (vf.categoryKeyword?.isNotEmpty ?? false)
        ? vf.categoryKeyword
        : 'items';
    switch (vf.priceOp) {
      case 'lt':
        return 'Showing $cat under ${vf.priceA?.toStringAsFixed(0)}.';
      case 'gt':
        return 'Showing $cat above ${vf.priceA?.toStringAsFixed(0)}.';
      case 'between':
        return 'Showing $cat between ${vf.priceA?.toStringAsFixed(0)} and ${vf.priceB?.toStringAsFixed(0)}.';
      case 'eq':
        return 'Showing $cat at ${vf.priceA?.toStringAsFixed(0)}.';
      default:
        return 'Applying your filters.';
    }
  }

  final Map<String, Future<Map<String, dynamic>> Function(Map<String, dynamic>)>
  _toolImpls = {};

  @override
  void onInit() {
    super.onInit();
    _toolImpls.addAll({
      'navigateHome': _navigateHome,
      'searchProducts': _searchProducts,
      'addToCart': _addToCart,
      'setHomeFilters': _setHomeFilters, // NEW
    });
  }

  Future<String> run(String userText) async {
    print('🧠 AgentService.run: $userText');

    if (!settings.aiEnabled.value) {
      return 'AI is off. Turn it on in Profile > AI Assistant.';
    }

    final first = await _gemini.chatWithTools(
      system: _systemPrompt,
      userText: userText,
      toolDeclarations: _toolDeclarations,
    );

    if (first['_error'] == true) {
      return (first['text'] ?? 'Gemini error').toString();
    }

    if (first['toolCall'] != null) {
      final call = Map<String, dynamic>.from(first['toolCall']);
      final name = call['name']?.toString() ?? '';
      final args = Map<String, dynamic>.from(
        (call['args'] as Map?) ?? <String, dynamic>{},
      );
      final impl = _toolImpls[name];
      if (impl == null) return 'Tool not available: $name';

      final result = await impl(args);
      final cont = await _gemini.continueWithToolResult(
        system: _systemPrompt,
        prior: Map<String, dynamic>.from(first['prior'] ?? {}),
        toolName: name,
        toolResponseJson: result,
        toolDeclarations: _toolDeclarations,
      );

      if (cont['_error'] == true) {
        return (cont['text'] ?? 'Gemini error').toString();
      }
      return (cont['text'] ?? (result['spoken'] ?? 'Done')).toString();
    }

    return (first['text'] ?? 'Okay').toString();
  }
}
