import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lets_talk/Screens/app_colors.dart';

// =====================================================================
// 🌍 COUNTRY CODE for the phone number (sign up / log in / forgot password)
//
//   Students live in many countries. They pick their country (+91, +971 …)
//   and type their number. The OTP SMS goes to +<code> <number>.
//
//   Login number used by the server (10 digits):
//     India   → the 10-digit number
//     others  → last 10 digits of <code + number>
//   The server does the same (utils/phoneCountry.js → fromParts).
// =====================================================================

class PhoneCountry {
  final String name;
  final String flag;
  final String dial; // "91", "971" …
  final int minLen; // national number length (without the leading 0)
  final int maxLen;

  const PhoneCountry(this.name, this.flag, this.dial, this.minLen, this.maxLen);

  String get plus => '+$dial';
  bool get isIndia => dial == '91';

  static const PhoneCountry india = PhoneCountry('India', '🇮🇳', '91', 10, 10);

  /// most used first, then A–Z
  static const List<PhoneCountry> all = [
    india,
    PhoneCountry('United Arab Emirates', '🇦🇪', '971', 9, 9),
    PhoneCountry('Saudi Arabia', '🇸🇦', '966', 9, 9),
    PhoneCountry('Qatar', '🇶🇦', '974', 8, 8),
    PhoneCountry('Kuwait', '🇰🇼', '965', 8, 8),
    PhoneCountry('Oman', '🇴🇲', '968', 8, 8),
    PhoneCountry('Bahrain', '🇧🇭', '973', 8, 8),
    PhoneCountry('United States', '🇺🇸', '1', 10, 10),
    PhoneCountry('Canada', '🇨🇦', '1', 10, 10),
    PhoneCountry('United Kingdom', '🇬🇧', '44', 10, 10),
    PhoneCountry('Australia', '🇦🇺', '61', 9, 9),
    PhoneCountry('Singapore', '🇸🇬', '65', 8, 8),
    PhoneCountry('Malaysia', '🇲🇾', '60', 9, 10),
    PhoneCountry('Nepal', '🇳🇵', '977', 10, 10),
    PhoneCountry('Sri Lanka', '🇱🇰', '94', 9, 9),
    PhoneCountry('Bangladesh', '🇧🇩', '880', 10, 10),
    PhoneCountry('Bhutan', '🇧🇹', '975', 8, 8),
    PhoneCountry('Maldives', '🇲🇻', '960', 7, 7),
    PhoneCountry('Afghanistan', '🇦🇫', '93', 9, 9),
    PhoneCountry('Belgium', '🇧🇪', '32', 9, 9),
    PhoneCountry('China', '🇨🇳', '86', 11, 11),
    PhoneCountry('Denmark', '🇩🇰', '45', 8, 8),
    PhoneCountry('Egypt', '🇪🇬', '20', 10, 10),
    PhoneCountry('Fiji', '🇫🇯', '679', 7, 7),
    PhoneCountry('Finland', '🇫🇮', '358', 9, 10),
    PhoneCountry('France', '🇫🇷', '33', 9, 9),
    PhoneCountry('Germany', '🇩🇪', '49', 10, 11),
    PhoneCountry('Hong Kong', '🇭🇰', '852', 8, 8),
    PhoneCountry('Indonesia', '🇮🇩', '62', 9, 12),
    PhoneCountry('Ireland', '🇮🇪', '353', 9, 9),
    PhoneCountry('Italy', '🇮🇹', '39', 9, 10),
    PhoneCountry('Japan', '🇯🇵', '81', 10, 10),
    PhoneCountry('Jordan', '🇯🇴', '962', 9, 9),
    PhoneCountry('Kenya', '🇰🇪', '254', 9, 9),
    PhoneCountry('Mauritius', '🇲🇺', '230', 8, 8),
    PhoneCountry('Netherlands', '🇳🇱', '31', 9, 9),
    PhoneCountry('New Zealand', '🇳🇿', '64', 8, 10),
    PhoneCountry('Nigeria', '🇳🇬', '234', 10, 10),
    PhoneCountry('Norway', '🇳🇴', '47', 8, 8),
    PhoneCountry('Pakistan', '🇵🇰', '92', 10, 10),
    PhoneCountry('Philippines', '🇵🇭', '63', 10, 10),
    PhoneCountry('Poland', '🇵🇱', '48', 9, 9),
    PhoneCountry('Russia', '🇷🇺', '7', 10, 10),
    PhoneCountry('South Africa', '🇿🇦', '27', 9, 9),
    PhoneCountry('South Korea', '🇰🇷', '82', 9, 10),
    PhoneCountry('Spain', '🇪🇸', '34', 9, 9),
    PhoneCountry('Sweden', '🇸🇪', '46', 9, 9),
    PhoneCountry('Switzerland', '🇨🇭', '41', 9, 9),
    PhoneCountry('Tanzania', '🇹🇿', '255', 9, 9),
    PhoneCountry('Thailand', '🇹🇭', '66', 9, 9),
    PhoneCountry('Turkey', '🇹🇷', '90', 10, 10),
    PhoneCountry('Uganda', '🇺🇬', '256', 9, 9),
    PhoneCountry('Vietnam', '🇻🇳', '84', 9, 10),
  ];

  /// number as typed, digits only, without the leading 0 (050… → 50…)
  String national(String typed) {
    var d = typed.replaceAll(RegExp(r'\D'), '');
    // pasted with the country code in front (+971 50…) → remove it
    if (d.length > maxLen && d.startsWith(dial)) d = d.substring(dial.length);
    return d.replaceFirst(RegExp(r'^0+'), '');
  }

  /// the 10-digit login number the server uses
  String loginKey(String typed) {
    final n = national(typed);
    if (isIndia) return n;
    final full = '$dial$n';
    return full.length > 10 ? full.substring(full.length - 10) : full;
  }

  /// null = OK, else the error to show under the field
  String? validate(String? typed) {
    final n = national(typed ?? '');
    if (n.isEmpty) return 'Enter your phone number';
    if (isIndia) {
      return n.length == 10 && RegExp(r'^[6-9]').hasMatch(n)
          ? null
          : 'Enter a valid 10-digit number';
    }
    if (n.length < minLen || n.length > maxLen) {
      return minLen == maxLen
          ? 'Enter a $minLen-digit $name number'
          : 'Enter a $minLen–$maxLen digit $name number';
    }
    if ('$dial$n'.length < 10) return 'This number is too short';
    return null;
  }

  String get hint => isIndia
      ? 'Enter your 10-digit number'
      : '$name number ($minLen${minLen == maxLen ? '' : '–$maxLen'} digits)';

  /// what the server needs: login phone + country + number
  Map<String, String> body(String typed) => {
    'phone': loginKey(typed),
    'countryCode': dial,
    'number': national(typed),
  };

  /// "+971 50 123 4567" style for messages
  String pretty(String typed) => '$plus ${national(typed)}';
}

/// "🇮🇳 +91 ▾" button — opens the country list
class CountryCodeButton extends StatelessWidget {
  final Rx<PhoneCountry> selected;
  final VoidCallback? onChanged;
  final bool? dark;
  const CountryCodeButton({
    super.key,
    required this.selected,
    this.onChanged,
    this.dark,
  });

  @override
  Widget build(BuildContext context) {
    final dark = this.dark ?? Theme.of(context).brightness == Brightness.dark;
    return Obx(() {
      final c = selected.value;
      return InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () async {
          final picked = await showCountryPicker(context, current: c);
          if (picked != null) {
            selected.value = picked;
            onChanged?.call();
          }
        },
        child: Container(
          height: 50,
          padding: const EdgeInsets.symmetric(horizontal: 10),
          decoration: BoxDecoration(
            color: dark ? AppColors.darkSurface2 : AppColors.surfaceSoft,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: dark ? AppColors.darkBorder : AppColors.border,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(c.flag, style: const TextStyle(fontSize: 18)),
              const SizedBox(width: 5),
              Text(
                c.plus,
                style: GoogleFonts.poppins(
                  color: dark ? AppColors.darkText : AppColors.text,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
              Icon(
                Icons.arrow_drop_down_rounded,
                color: dark ? AppColors.teal : AppColors.navy,
              ),
            ],
          ),
        ),
      );
    });
  }
}

/// Phone field with the country button on the left. Same look as the other fields.
class CountryPhoneField extends StatelessWidget {
  final Rx<PhoneCountry> country;
  final TextEditingController controller;
  final String label;
  final bool dark;

  const CountryPhoneField({
    super.key,
    required this.country,
    required this.controller,
    this.label = 'Phone Number',
    this.dark = false,
  });

  @override
  Widget build(BuildContext context) {
    final text = dark ? AppColors.darkText : AppColors.text;
    final secondary = dark
        ? AppColors.darkTextSecondary
        : AppColors.textSecondary;
    final fill = dark ? AppColors.darkSurface2 : AppColors.surfaceSoft;
    final border = dark ? AppColors.darkBorder : AppColors.border;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: GoogleFonts.poppins(
            color: text,
            fontSize: 11.5,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 6),
        Obx(() {
          final c = country.value;
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CountryCodeButton(selected: country, dark: dark),
              const SizedBox(width: 8),
              Expanded(
                child: TextFormField(
                  controller: controller,
                  keyboardType: TextInputType.phone,
                  autofillHints: const [AutofillHints.telephoneNumberNational],
                  validator: c.validate,
                  scrollPadding: const EdgeInsets.only(bottom: 120),
                  style: GoogleFonts.poppins(
                    color: text,
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                  ),
                  decoration: InputDecoration(
                    filled: true,
                    fillColor: fill,
                    prefixIcon: Icon(
                      Icons.phone_outlined,
                      color: dark ? AppColors.teal : AppColors.navy,
                      size: 19,
                    ),
                    hintText: c.hint,
                    hintStyle: GoogleFonts.poppins(
                      color: secondary.withValues(alpha: 0.7),
                      fontSize: 11.5,
                    ),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 13,
                      vertical: 14,
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(color: border),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(
                        color: dark ? AppColors.teal : AppColors.navy,
                        width: 1.4,
                      ),
                    ),
                    errorBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: AppColors.error),
                    ),
                    focusedErrorBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(
                        color: AppColors.error,
                        width: 1.4,
                      ),
                    ),
                    errorStyle: GoogleFonts.poppins(
                      color: AppColors.error,
                      fontSize: 9.5,
                    ),
                    errorMaxLines: 2,
                  ),
                ),
              ),
            ],
          );
        }),
      ],
    );
  }
}

/// Bottom sheet: search + list of countries
Future<PhoneCountry?> showCountryPicker(
  BuildContext context, {
  PhoneCountry? current,
}) {
  return showModalBottomSheet<PhoneCountry>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _CountrySheet(current: current),
  );
}

class _CountrySheet extends StatefulWidget {
  final PhoneCountry? current;
  const _CountrySheet({this.current});

  @override
  State<_CountrySheet> createState() => _CountrySheetState();
}

class _CountrySheetState extends State<_CountrySheet> {
  String _q = '';

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final text = dark ? AppColors.darkText : AppColors.text;
    final secondary = dark
        ? AppColors.darkTextSecondary
        : AppColors.textSecondary;
    final q = _q.trim().toLowerCase().replaceAll('+', '');
    final list = q.isEmpty
        ? PhoneCountry.all
        : PhoneCountry.all
              .where(
                (c) => c.name.toLowerCase().contains(q) || c.dial.startsWith(q),
              )
              .toList();

    return DraggableScrollableSheet(
      initialChildSize: 0.75,
      minChildSize: 0.4,
      maxChildSize: 0.92,
      expand: false,
      // Material (not a coloured Container) → ListTile taps / splashes draw correctly
      builder: (_, scroll) => Material(
        color: dark ? AppColors.darkSurface : AppColors.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        clipBehavior: Clip.antiAlias,
        child: Column(
          children: [
            const SizedBox(height: 10),
            Container(
              width: 42,
              height: 4,
              decoration: BoxDecoration(
                color: dark ? AppColors.darkBorder : AppColors.border,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 14, 18, 6),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'Choose your country',
                      style: GoogleFonts.poppins(
                        color: text,
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: Icon(Icons.close_rounded, color: secondary),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: TextField(
                autofocus: false,
                onChanged: (v) => setState(() => _q = v),
                style: GoogleFonts.poppins(color: text, fontSize: 13),
                decoration: InputDecoration(
                  hintText: 'Search country or code',
                  hintStyle: GoogleFonts.poppins(
                    color: secondary,
                    fontSize: 12,
                  ),
                  prefixIcon: Icon(Icons.search_rounded, color: secondary),
                  filled: true,
                  fillColor: dark
                      ? AppColors.darkSurface2
                      : AppColors.surfaceSoft,
                  isDense: true,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
            ),
            Expanded(
              child: list.isEmpty
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Text(
                          'Country not in the list? Please contact the institute.',
                          textAlign: TextAlign.center,
                          style: GoogleFonts.poppins(
                            color: secondary,
                            fontSize: 12.5,
                          ),
                        ),
                      ),
                    )
                  : ListView.builder(
                      controller: scroll,
                      itemCount: list.length,
                      itemBuilder: (_, i) {
                        final c = list[i];
                        final sel =
                            widget.current != null &&
                            widget.current!.dial == c.dial &&
                            widget.current!.name == c.name;
                        return ListTile(
                          onTap: () => Navigator.pop(context, c),
                          leading: Text(
                            c.flag,
                            style: const TextStyle(fontSize: 24),
                          ),
                          title: Text(
                            c.name,
                            style: GoogleFonts.poppins(
                              color: text,
                              fontSize: 13.5,
                              fontWeight: sel
                                  ? FontWeight.w700
                                  : FontWeight.w500,
                            ),
                          ),
                          trailing: Text(
                            c.plus,
                            style: GoogleFonts.poppins(
                              color: sel ? AppColors.teal : secondary,
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          selected: sel,
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
