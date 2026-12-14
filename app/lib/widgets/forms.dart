import 'package:flutter/material.dart';

import '../l10n/gen/app_localizations.dart';
import '../theme.dart';

/// Broj iz polja: prihvata i zarez i tačku (2,5 ili 2.5). Prazno je 0, pogrešno null.
double? parseNumber(String s) {
  final t = s.trim().replaceAll(' ', '').replaceAll(',', '.');
  if (t.isEmpty) return 0;
  final v = double.tryParse(t);
  return v == null || v < 0 ? null : v;
}

/// Ceo broj iz polja. Prazno je 0, pogrešno null.
int? parseCount(String s) {
  final t = s.trim().replaceAll(' ', '').replaceAll('.', '');
  if (t.isEmpty) return 0;
  final v = int.tryParse(t);
  return v == null || v < 0 ? null : v;
}

/// Godina sadnje iz polja: prazno je null (nije uneta), ok je false ako
/// nije godina od 1900 do sledeće godine.
({bool ok, int? year}) parsePlantedYear(String s) {
  final t = s.trim();
  if (t.isEmpty) return (ok: true, year: null);
  final y = int.tryParse(t);
  if (y == null || y < 1900 || y > DateTime.now().year + 1) return (ok: false, year: null);
  return (ok: true, year: y);
}

/// Polje za godinu sadnje (nije obavezno).
class PlantedYearField extends StatelessWidget {
  const PlantedYearField({super.key, required this.controller, this.onChanged});
  final TextEditingController controller;
  final ValueChanged<String>? onChanged;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return TextField(
      controller: controller,
      onChanged: onChanged,
      keyboardType: TextInputType.number,
      maxLength: 4,
      style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
      decoration: fieldDecoration(l.plantedYear,
              hint: l.plantedYearHint, error: parsePlantedYear(controller.text).ok ? null : l.badPlantedYear)
          .copyWith(counterText: ''),
    );
  }
}

/// Broj za polje: bez nepotrebnih decimala, sa zarezom na srpskom; 0 je prazno.
String numberText(AppLocalizations l, double? v) {
  if (v == null || v == 0) return '';
  final s = v.toStringAsFixed(2).replaceAll(RegExp(r'\.?0+$'), '');
  return l.localeName.startsWith('en') ? s : s.replaceAll('.', ',');
}

InputDecoration fieldDecoration(String label, {String? hint, String? suffix, String? error, String? helper}) =>
    InputDecoration(
      labelText: label,
      hintText: hint,
      suffixText: suffix,
      errorText: error,
      helperText: helper,
      helperMaxLines: 5,
      helperStyle: const TextStyle(fontSize: 15, color: AppColors.muted),
      errorMaxLines: 3,
      filled: true,
      fillColor: AppColors.surface,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
    );

/// Polje za broj sa jedinicom; crveno ako nije broj.
class NumberField extends StatelessWidget {
  const NumberField({
    super.key,
    required this.controller,
    required this.label,
    this.suffix,
    this.hint,
    this.helper,
    this.integer = false,
    this.onChanged,
  });

  final TextEditingController controller;
  final String label;
  final String? suffix;
  final String? hint;
  final String? helper;
  final bool integer;
  final ValueChanged<String>? onChanged;

  bool get invalid => integer ? parseCount(controller.text) == null : parseNumber(controller.text) == null;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return TextField(
      controller: controller,
      onChanged: onChanged,
      keyboardType: TextInputType.numberWithOptions(decimal: !integer),
      style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
      decoration:
          fieldDecoration(label, suffix: suffix, hint: hint, helper: helper, error: invalid ? l.badNumber : null),
    );
  }
}

/// Dugme za čuvanje na dnu ekrana.
class SaveBar extends StatelessWidget {
  const SaveBar({super.key, required this.label, required this.onPressed});
  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => SafeArea(
        child: Center(
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
              child: FilledButton(
                style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(68)),
                onPressed: onPressed,
                child: Text(label),
              ),
            ),
          ),
        ),
      );
}
