import 'package:ecommerc_ui_kit/models/profile_model.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class MyDetailsPage extends StatefulWidget {
  const MyDetailsPage({super.key, this.onBack, this.onSave});
  final VoidCallback? onBack;
  final Future<void> Function(Map<String, dynamic> data)? onSave;

  @override
  State<MyDetailsPage> createState() => _MyDetailsPageState();
}

enum Interest { womenswear, menswear }

class _MyDetailsPageState extends State<MyDetailsPage> {
  // -------- Profile se initial values (Get.arguments) --------
  late final ProfileModel? _profile = Get.arguments is ProfileModel
      ? Get.arguments as ProfileModel
      : null;

  Map<String, dynamic> _deriveInitial(ProfileModel? p) {
    // Defaults in case profile null ho
    String f = 'Arshad', l = 'Nasir', e = 'qureshiarshad947@gmail.com';
    if (p != null) {
      final parts = (p.name)
          .trim()
          .split(RegExp(r'\s+'))
          .where((s) => s.isNotEmpty)
          .toList();
      if (parts.isNotEmpty) f = parts.first;
      if (parts.length > 1) l = parts.sublist(1).join(' ');
      e = p.email;
    }
    return {
      'firstName': f,
      'lastName': l,
      'email': e,
      'dob': DateTime(2000, 1, 1),
      'interest': Interest.menswear,
    };
  }

  late final Map<String, dynamic> _initial = _deriveInitial(_profile);

  // --- Controllers / state ---
  late final TextEditingController firstNameC;
  late final TextEditingController lastNameC;
  late final TextEditingController emailC;
  DateTime? dob;
  Interest? interest;

  final _formKey = GlobalKey<FormState>();
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    firstNameC = TextEditingController(text: _initial['firstName'] as String);
    lastNameC = TextEditingController(text: _initial['lastName'] as String);
    emailC = TextEditingController(text: _initial['email'] as String);
    dob = _initial['dob'] as DateTime;
    interest = _initial['interest'] as Interest;
    for (final c in [firstNameC, lastNameC, emailC]) {
      c.addListener(_onChanged);
    }
  }

  @override
  void dispose() {
    firstNameC.dispose();
    lastNameC.dispose();
    emailC.dispose();
    super.dispose();
  }

  // ——— Helpers ———

  bool get _changed =>
      firstNameC.text.trim() != (_initial['firstName'] as String) ||
      lastNameC.text.trim() != (_initial['lastName'] as String) ||
      emailC.text.trim() != (_initial['email'] as String) ||
      dob != (_initial['dob'] as DateTime) ||
      interest != (_initial['interest'] as Interest);

  bool get _canSave =>
      _changed &&
      (_formKey.currentState?.validate() ?? false) &&
      dob != null &&
      interest != null;

  void _onChanged() => setState(() {});

  Future<void> _pickDOB() async {
    final now = DateTime.now();
    final first = DateTime(1900, 1, 1);
    final last = DateTime(now.year, now.month, now.day);
    final picked = await showDatePicker(
      context: context,
      initialDate: dob ?? DateTime(2000, 1, 1),
      firstDate: first,
      lastDate: last,
      helpText: 'DATE OF BIRTH',
      builder: (ctx, child) => Theme(
        data: Theme.of(ctx).copyWith(
          colorScheme: const ColorScheme.light(
            primary: Colors.black,
            onPrimary: Colors.white,
            onSurface: Colors.black87,
          ),
        ),
        child: child!,
      ),
    );
    if (picked != null) {
      setState(() => dob = picked);
    }
  }

  Future<void> _save() async {
    if (!_canSave) return;
    setState(() => _saving = true);
    try {
      final payload = {
        'firstName': firstNameC.text.trim(),
        'lastName': lastNameC.text.trim(),
        'email': emailC.text.trim(),
        'dob': dob?.toIso8601String(),
        'interest': interest == Interest.womenswear ? 'Womenswear' : 'Menswear',
      };
      await widget.onSave?.call(payload);

      // snapshot update
      _initial
        ..['firstName'] = firstNameC.text.trim()
        ..['lastName'] = lastNameC.text.trim()
        ..['email'] = emailC.text.trim()
        ..['dob'] = dob!
        ..['interest'] = interest!;
      if (mounted) setState(() {}); // refresh disabled state

      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Changes saved')));
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  // ——— UI ———
  @override
  Widget build(BuildContext context) {
    const labelStyle = TextStyle(
      fontSize: 11,
      letterSpacing: 0.7,
      color: Color(0xFF9B9B9B),
      fontWeight: FontWeight.w600,
    );
    const textColor = Color(0xFF1A1A1A);

    InputBorder _underline() => const UnderlineInputBorder(
      borderSide: BorderSide(color: Color(0xFFE0E0E0), width: 1),
    );

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Form(
          key: _formKey,
          onChanged: _onChanged,
          child: Column(
            children: [
              // Header
              SizedBox(
                height: 48,
                child: Row(
                  children: [
                    InkWell(
                      onTap: widget.onBack ?? () => Navigator.maybePop(context),
                      child: const Padding(
                        padding: EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        child: Icon(
                          Icons.chevron_left,
                          size: 24,
                          color: textColor,
                        ),
                      ),
                    ),
                    const Expanded(
                      child: Center(
                        child: Text(
                          'MY DETAILS',
                          style: TextStyle(
                            fontSize: 14,
                            color: textColor,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.6,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 24),
                  ],
                ),
              ),

              const Divider(height: 1, color: Color(0xFFF0F0F0)),

              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('FIRST NAME', style: labelStyle),
                      TextFormField(
                        controller: firstNameC,
                        style: const TextStyle(color: textColor, fontSize: 16),
                        cursorColor: Colors.black,
                        decoration: InputDecoration(
                          isDense: true,
                          contentPadding: const EdgeInsets.symmetric(
                            vertical: 10,
                          ),
                          enabledBorder: _underline(),
                          focusedBorder: _underline(),
                        ),
                        validator: (v) =>
                            (v == null || v.trim().isEmpty) ? 'Required' : null,
                      ),
                      const SizedBox(height: 12),

                      const Text('LAST NAME', style: labelStyle),
                      TextFormField(
                        controller: lastNameC,
                        style: const TextStyle(color: textColor, fontSize: 16),
                        cursorColor: Colors.black,
                        decoration: InputDecoration(
                          isDense: true,
                          contentPadding: const EdgeInsets.symmetric(
                            vertical: 10,
                          ),
                          enabledBorder: _underline(),
                          focusedBorder: _underline(),
                        ),
                        validator: (v) =>
                            (v == null || v.trim().isEmpty) ? 'Required' : null,
                      ),
                      const SizedBox(height: 12),

                      const Text('EMAIL ADDRESS', style: labelStyle),
                      TextFormField(
                        controller: emailC,
                        keyboardType: TextInputType.emailAddress,
                        style: const TextStyle(color: textColor, fontSize: 16),
                        cursorColor: Colors.black,
                        decoration: InputDecoration(
                          isDense: true,
                          contentPadding: const EdgeInsets.symmetric(
                            vertical: 10,
                          ),
                          enabledBorder: _underline(),
                          focusedBorder: _underline(),
                        ),
                        validator: (v) {
                          final s = v?.trim() ?? '';
                          final ok = RegExp(
                            r'^[^@\s]+@[^@\s]+\.[^@\s]+$',
                          ).hasMatch(s);
                          return ok ? null : 'Enter a valid email';
                        },
                      ),
                      const SizedBox(height: 12),

                      // Uncomment if/when you want DOB picker
                      // const Text('DATE OF BIRTH', style: labelStyle),
                      // InkWell(
                      //   onTap: _pickDOB,
                      //   child: InputDecorator(
                      //     isFocused: false,
                      //     decoration: InputDecoration(
                      //       isDense: true,
                      //       enabledBorder: _underline(),
                      //       focusedBorder: _underline(),
                      //       contentPadding: const EdgeInsets.symmetric(vertical: 12),
                      //       suffixIcon: const Icon(Icons.expand_more, color: Color(0xFF1A1A1A)),
                      //     ),
                      //     child: Padding(
                      //       padding: const EdgeInsets.only(left: 0, right: 8),
                      //       child: Text(
                      //         dob == null ? '' : DateFormat('dd MMMM yyyy').format(dob!),
                      //         style: const TextStyle(fontSize: 16, color: textColor),
                      //       ),
                      //     ),
                      //   ),
                      // ),
                      const SizedBox(height: 20),

                      // Interest radios (optional)
                      // const Text('MOSTLY INTERESTED IN:', style: labelStyle),
                      // const SizedBox(height: 10),
                      // _RadioRow<Interest>(
                      //   label: 'Womenswear',
                      //   value: Interest.womenswear,
                      //   groupValue: interest,
                      //   onChanged: (v) => setState(() => interest = v),
                      // ),
                      // const SizedBox(height: 6),
                      // _RadioRow<Interest>(
                      //   label: 'Menswear',
                      //   value: Interest.menswear,
                      //   groupValue: interest,
                      //   onChanged: (v) => setState(() => interest = v),
                      // ),
                      const SizedBox(height: 24),

                      // SAVE CHANGES
                      SizedBox(
                        width: double.infinity,
                        height: 44,
                        child: ElevatedButton(
                          onPressed: (_canSave && !_saving) ? _save : null,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: _canSave
                                ? Colors.black
                                : const Color(0xFFD9D9D9),
                            foregroundColor: Colors.white,
                            elevation: 0,
                            disabledBackgroundColor: const Color(0xFFD9D9D9),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(4),
                            ),
                          ),
                          child: _saving
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : const Text(
                                  'SAVE CHANGES',
                                  style: TextStyle(
                                    letterSpacing: 1,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              // Bottom light grey bar
              const SizedBox(height: 12),
              const SizedBox(
                height: 16,
                width: double.infinity,
                child: ColoredBox(color: Color(0xFFF2F2F2)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/* ---------- Small widgets ---------- */

class _RadioRow<T> extends StatelessWidget {
  const _RadioRow({
    required this.label,
    required this.value,
    required this.groupValue,
    required this.onChanged,
  });

  final String label;
  final T value;
  final T? groupValue;
  final ValueChanged<T?> onChanged;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Radio<T>(
          value: value,
          groupValue: groupValue,
          onChanged: onChanged,
          activeColor: Colors.black,
          visualDensity: VisualDensity.compact,
        ),
        const SizedBox(width: 4),
        Text(
          label,
          style: const TextStyle(fontSize: 15, color: Color(0xFF1A1A1A)),
        ),
      ],
    );
  }
}
