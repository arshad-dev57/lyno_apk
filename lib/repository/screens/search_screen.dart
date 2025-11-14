// lib/pages/search_screen.dart
import 'package:ecommerc_ui_kit/controller/search_controller.dart';
import 'package:ecommerc_ui_kit/repository/screens/searchable_prodcut_screen.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});
  @override
  State<SearchScreen> createState() => _SearchScreenState();
}
class _SearchScreenState extends State<SearchScreen> {
  late final SearchControllerClass c;
  final TextEditingController _ctrl = TextEditingController();
  final FocusNode _focus = FocusNode();
  late stt.SpeechToText _speech;
  bool _speechReady = false;
  bool _listening = false;

  @override
  void initState() {
    super.initState();
    c = Get.put(SearchControllerClass());
    _initSpeech();
  }

  Future<void> _initSpeech() async {
    _speech = stt.SpeechToText();
    _speechReady = await _speech.initialize(
      onStatus: (s) {
        if (s == "done" || s == "notListening") {
          setState(() => _listening = false);
        }
      },
      onError: (_) => setState(() => _listening = false),
    );
    setState(() {});
  }

  Future<void> _toggleVoice() async {
    if (!_speechReady) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text("Voice not available.")));
      return;
    }
    if (_listening) {
      await _speech.stop();
      setState(() => _listening = false);
      return;
    }
    setState(() => _listening = true);

    await _speech.listen(
      onResult: (res) {
        final text = res.recognizedWords;
        if (text.isNotEmpty) {
          _ctrl.text = text;
          _ctrl.selection = TextSelection.fromPosition(
            TextPosition(offset: _ctrl.text.length),
          );
          c.setQuery(text);
          c.getSuggestions(text);
        }
      },
      listenFor: const Duration(seconds: 8),
      pauseFor: const Duration(seconds: 2),
      partialResults: true,
      cancelOnError: true,
    );
  }

  void _clear() {
    _ctrl.clear();
    c.setQuery("");
    c.clearSuggestions();
    _focus.requestFocus();
  }

  void _goToKeyword(String k) {
    final s = k.trim();
    if (s.isEmpty) return;
    c.addRecent(s);
    c.clearSuggestions();
    Get.to(() => SearchableProductScreen(initialQuery: s));
  }

  @override
  void dispose() {
    _ctrl.dispose();
    _focus.dispose();
    _speech.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: theme.colorScheme.surface,
      body: SafeArea(
        child: GestureDetector(
          onTap: () => c.clearSuggestions(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 8),

              // Top bar with back + pill search
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Row(
                  children: [
                    _RoundIconBtn(
                      icon: Icons.arrow_back,
                      onTap: () {
                        c.clearSuggestions();
                        Navigator.of(context).maybePop();
                      },
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Container(
                        height: 44,
                        decoration: BoxDecoration(
                          color: theme.colorScheme.surface,
                          borderRadius: BorderRadius.circular(28),
                          border: Border.all(
                            color: theme.colorScheme.outlineVariant.withOpacity(
                              0.5,
                            ),
                          ),
                          boxShadow: const [
                            BoxShadow(
                              blurRadius: 8,
                              offset: Offset(0, 2),
                              color: Color(0x14000000),
                            ),
                          ],
                        ),
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        child: Row(
                          children: [
                            const Icon(Icons.search, size: 20),
                            const SizedBox(width: 8),
                            Expanded(
                              child: TextField(
                                controller: _ctrl,
                                focusNode: _focus,
                                decoration: const InputDecoration(
                                  hintText: "Search",
                                  border: InputBorder.none,
                                  isCollapsed: true,
                                ),
                                textInputAction: TextInputAction.search,
                                onChanged: (txt) {
                                  c.setQuery(txt);
                                  c.getSuggestions(txt);
                                },
                                onSubmitted: (_) => _goToKeyword(_ctrl.text),
                              ),
                            ),
                            if (_ctrl.text.isNotEmpty)
                              _RoundIconBtn(icon: Icons.close, onTap: _clear),
                            const SizedBox(width: 4),
                            _RoundIconBtn(
                              icon: _listening ? Icons.mic : Icons.mic_none,
                              onTap: _toggleVoice,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 10),

              // Suggestions dropdown OR Recent (when suggestions empty)
              Obx(() {
                if (c.suggestions.isNotEmpty) {
                  return _SuggestionsBox(
                    items: c.suggestions,
                    query: _ctrl.text,
                    onPick: (s) {
                      _ctrl.text = s;
                      _ctrl.selection = TextSelection.fromPosition(
                        TextPosition(offset: _ctrl.text.length),
                      );
                      _goToKeyword(s);
                    },
                    trailing: const Icon(Icons.north_east, size: 18),
                  );
                }

                if (_ctrl.text.trim().isEmpty && c.recent.isNotEmpty) {
                  return _RecentBox(
                    items: c.recent,
                    onPick: (s) {
                      _ctrl.text = s;
                      _ctrl.selection = TextSelection.fromPosition(
                        TextPosition(offset: _ctrl.text.length),
                      );
                      _goToKeyword(s);
                    },
                    onRemove: (s) => c.removeRecent(s),
                    onClearAll: c.clearAllRecent,
                  );
                }
                return const SizedBox.shrink();
              }),
            ],
          ),
        ),
      ),
    );
  }
}

// ---------- UI widgets ----------

class _SuggestionsBox extends StatelessWidget {
  final List<String> items;
  final String query;
  final void Function(String) onPick;
  final Widget trailing;

  const _SuggestionsBox({
    required this.items,
    required this.query,
    required this.onPick,
    required this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 12),
      padding: const EdgeInsets.symmetric(vertical: 4),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: theme.colorScheme.outlineVariant.withOpacity(0.3),
        ),
        boxShadow: const [
          BoxShadow(
            blurRadius: 8,
            offset: Offset(0, 2),
            color: Color(0x14000000),
          ),
        ],
      ),
      constraints: const BoxConstraints(maxHeight: 360),
      child: ListView.separated(
        shrinkWrap: true,
        itemCount: items.length,
        separatorBuilder: (_, __) => Divider(
          height: 1,
          color: theme.colorScheme.outlineVariant.withOpacity(0.25),
        ),
        itemBuilder: (_, i) {
          final s = items[i];
          return ListTile(
            dense: true,
            contentPadding: const EdgeInsets.symmetric(horizontal: 12),
            title: _HighlightAll(query: query, full: s),
            trailing: trailing,
            onTap: () => onPick(s),
          );
        },
      ),
    );
  }
}

class _RecentBox extends StatelessWidget {
  final List<String> items;
  final void Function(String) onPick;
  final void Function(String) onRemove;
  final VoidCallback onClearAll;

  const _RecentBox({
    required this.items,
    required this.onPick,
    required this.onRemove,
    required this.onClearAll,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 12),
      padding: const EdgeInsets.only(top: 8, bottom: 4),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: theme.colorScheme.outlineVariant.withOpacity(0.3),
        ),
        boxShadow: const [
          BoxShadow(
            blurRadius: 8,
            offset: Offset(0, 2),
            color: Color(0x14000000),
          ),
        ],
      ),
      constraints: const BoxConstraints(maxHeight: 360),
      child: Column(
        children: [
          // header
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            child: Row(
              children: [
                Text(
                  "Recent searches",
                  style: Theme.of(context).textTheme.labelLarge,
                ),
                const Spacer(),
                TextButton(
                  onPressed: onClearAll,
                  child: const Text("Clear all"),
                ),
              ],
            ),
          ),
          const Divider(height: 1),

          // list
          Expanded(
            child: ListView.separated(
              itemCount: items.length,
              separatorBuilder: (_, __) => Divider(
                height: 1,
                color: theme.colorScheme.outlineVariant.withOpacity(0.25),
              ),
              itemBuilder: (_, i) {
                final s = items[i];
                return ListTile(
                  dense: true,
                  contentPadding: const EdgeInsets.symmetric(horizontal: 12),
                  leading: const Icon(Icons.history, size: 18),
                  title: Text(s, maxLines: 1, overflow: TextOverflow.ellipsis),
                  trailing: IconButton(
                    tooltip: "Remove",
                    icon: const Icon(Icons.remove_circle_outline),
                    onPressed: () => onRemove(s),
                  ),
                  onTap: () => onPick(s),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

/// Small circular icon button (used for back / clear / mic)
class _RoundIconBtn extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  const _RoundIconBtn({required this.icon, required this.onTap, super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          color: theme.colorScheme.surface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: theme.colorScheme.outlineVariant.withOpacity(0.5),
          ),
        ),
        alignment: Alignment.center,
        child: Icon(icon, size: 18),
      ),
    );
  }
}

/// Highlights **all** case-insensitive occurrences of `query` inside `full`.
class _HighlightAll extends StatelessWidget {
  final String query;
  final String full;
  const _HighlightAll({required this.query, required this.full, super.key});

  @override
  Widget build(BuildContext context) {
    if (query.trim().isEmpty) {
      return Text(full, maxLines: 1, overflow: TextOverflow.ellipsis);
    }
    final q = query.toLowerCase();
    final f = full;
    final fLower = full.toLowerCase();

    final spans = <TextSpan>[];
    int i = 0;
    while (i < f.length) {
      final hit = fLower.indexOf(q, i);
      if (hit < 0) {
        spans.add(TextSpan(text: f.substring(i)));
        break;
      }
      if (hit > i) spans.add(TextSpan(text: f.substring(i, hit)));
      spans.add(
        TextSpan(
          text: f.substring(hit, hit + q.length),
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
      );
      i = hit + q.length;
    }

    return RichText(
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      text: TextSpan(
        style: DefaultTextStyle.of(context).style,
        children: spans,
      ),
    );
  }
}
