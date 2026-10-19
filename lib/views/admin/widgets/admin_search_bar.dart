import 'package:apumart/views/admin/widgets/admin_design.dart';
import 'package:flutter/material.dart';

class AdminSearchBar extends StatelessWidget {
  final String hint;
  final ValueChanged<String> onChanged;

  const AdminSearchBar({
    super.key,
    required this.hint,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final brightness = Theme.of(context).brightness;

    final fillColor = brightness == Brightness.light
        ? colors.surfaceContainerLow
        : colors.surfaceContainerHighest;

    return TextField(
      onChanged: onChanged,
      style: TextStyle(fontSize: 13.5, color: colors.onSurface),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: TextStyle(
          fontSize: 13.5,
          color: colors.onSurfaceVariant,
        ),
        prefixIcon: Icon(
          Icons.search,
          size: 20,
          color: colors.onSurfaceVariant,
        ),
        filled: true,
        fillColor: fillColor,
        contentPadding: const EdgeInsets.symmetric(
          vertical: AdminDesign.md + 2,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AdminDesign.radiusSm),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AdminDesign.radiusSm),
          borderSide: BorderSide(
            color: colors.outlineVariant.withValues(alpha: 0.5),
            width: 1,
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AdminDesign.radiusSm),
          borderSide: BorderSide(color: colors.primary, width: 1.5),
        ),
      ),
    );
  }
}