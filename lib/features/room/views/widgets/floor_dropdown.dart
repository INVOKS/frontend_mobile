
import 'package:flutter/material.dart';

class FloorDropdown extends StatelessWidget {
  const FloorDropdown({
    super.key,
    required this.value,
    required this.items,
    required this.onChanged,
  });

  final String? value;
  final List<String> items;
  final ValueChanged<String?> onChanged;

  static const String allFloorsLabel = 'Semua Lantai';

  @override
  Widget build(BuildContext context) {
    final effectiveValue =
        (value != null && items.contains(value)) ? value : null;

    return Align(
      alignment: Alignment.centerRight,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
        child: SizedBox(
          width: 140,
          height: 40,
          child: DropdownButtonFormField<String>(
            key: ValueKey<String?>(effectiveValue),
            initialValue: effectiveValue,
            hint: const Text(
              allFloorsLabel,
              style: TextStyle(
                fontSize: 12,
                color: Color(0xFF555555),
              ),
            ),
            isExpanded: true,
            icon: const Icon(
              Icons.keyboard_arrow_down,
              size: 20,
              color: Color(0xFF666666),
            ),
            style: const TextStyle(
              fontSize: 12,
              color: Color(0xFF333333),
            ),
            decoration: InputDecoration(
              filled: true,
              fillColor: const Color(0xFFF9F9F9),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 10,
                vertical: 8,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(7),
                borderSide: const BorderSide(
                  color: Color(0xFFCCCCCC),
                ),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(7),
                borderSide: const BorderSide(
                  color: Color(0xFFCCCCCC),
                ),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(7),
                borderSide: const BorderSide(
                  color: Color(0xFF005B96),
                ),
              ),
            ),
            items: [
              const DropdownMenuItem<String>(
                value: null,
                child: Text(
                  allFloorsLabel,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              ...items.map((item) {
                return DropdownMenuItem<String>(
                  value: item,
                  child: Text(
                    item,
                    overflow: TextOverflow.ellipsis,
                  ),
                );
              }),
            ],
            onChanged: onChanged,
          ),
        ),
      ),
    );
  }
}
