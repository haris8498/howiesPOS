import 'package:flutter/material.dart';
import '../../config/app_colors.dart';
import '../../services/menu_flavor_registry.dart';

/// Dialog shown when ordering a Deal that contains customizable items (e.g. Pizzas)
/// with flavors, allowing the cashier to pick flavors for each deal component.
class DealFlavorSelectionDialog extends StatefulWidget {
  final String dealTitle;
  final double dealPrice;
  final List<Map<String, dynamic>> customizableComponents;

  const DealFlavorSelectionDialog({
    super.key,
    required this.dealTitle,
    required this.dealPrice,
    required this.customizableComponents,
  });

  /// Returns a formatted summary of chosen/fixed flavors (e.g. `Pizza: Chicken Tikka`),
  /// `""` if no customizable flavors exist, or `null` if the user cancelled.
  static Future<String?> show(
    BuildContext context, {
    required String dealTitle,
    required double dealPrice,
    required List<Map<String, dynamic>> components,
  }) async {
    final List<Map<String, dynamic>> customizable = [];
    final List<String> fixedNotes = [];

    for (final comp in components) {
      final itemName = comp['item_name']?.toString() ?? comp['name']?.toString() ?? '';
      final category = comp['category']?.toString() ?? '';
      final allowChoice = comp['allow_flavor_choice'] != false;
      final fixedFlavor = comp['selected_flavor']?.toString().trim();

      if (!allowChoice && fixedFlavor != null && fixedFlavor.isNotEmpty) {
        fixedNotes.add('$itemName: $fixedFlavor');
        continue;
      }

      final flavors = MenuFlavorRegistry.getFlavorsForItem(itemName, category: category);
      if (flavors.isNotEmpty) {
        customizable.add({
          'item_name': itemName,
          'category': category,
          'flavors': flavors,
          'default_flavor': (fixedFlavor != null && flavors.contains(fixedFlavor))
              ? fixedFlavor
              : flavors.first,
        });
      }
    }

    if (customizable.isEmpty) {
      return fixedNotes.join(', ');
    }

    final result = await showDialog<String>(
      context: context,
      barrierColor: Colors.black.withValues(alpha: 0.6),
      builder: (ctx) => DealFlavorSelectionDialog(
        dealTitle: dealTitle,
        dealPrice: dealPrice,
        customizableComponents: customizable,
      ),
    );

    if (result == null) return null;
    if (fixedNotes.isEmpty) return result;
    if (result.isEmpty) return fixedNotes.join(', ');
    return '${fixedNotes.join(', ')}, $result';
  }

  @override
  State<DealFlavorSelectionDialog> createState() => _DealFlavorSelectionDialogState();
}

class _DealFlavorSelectionDialogState extends State<DealFlavorSelectionDialog> {
  late final List<String> _selectedFlavors;

  @override
  void initState() {
    super.initState();
    _selectedFlavors = widget.customizableComponents
        .map((c) => c['default_flavor'] as String)
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Dialog(
      backgroundColor: isDark ? const Color(0xFF1E293B) : Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      child: Container(
        width: 460,
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: AppColors.primaryRed.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(Icons.local_offer_rounded, color: AppColors.primaryRed, size: 22),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.dealTitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: isDark ? Colors.white : const Color(0xFF0F172A),
                        ),
                      ),
                      Text(
                        'Select flavors for deal items • PKR ${widget.dealPrice.toStringAsFixed(0)}',
                        style: TextStyle(
                          fontSize: 12,
                          color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B),
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.pop(context, null),
                  icon: const Icon(Icons.close_rounded, size: 20),
                ),
              ],
            ),
            const SizedBox(height: 14),
            const Divider(height: 1),
            const SizedBox(height: 14),
            ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 340),
              child: ListView.separated(
                shrinkWrap: true,
                itemCount: widget.customizableComponents.length,
                separatorBuilder: (_, __) => const SizedBox(height: 12),
                itemBuilder: (ctx, idx) {
                  final comp = widget.customizableComponents[idx];
                  final itemName = comp['item_name'] as String;
                  final flavors = comp['flavors'] as List<String>;
                  final selected = _selectedFlavors[idx];

                  return Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: isDark ? const Color(0xFF0F172A) : const Color(0xFFF8FAFC),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          itemName,
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 13,
                            color: isDark ? Colors.white : const Color(0xFF0F172A),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: flavors.map((flavor) {
                            final isSelected = selected == flavor;
                            return ChoiceChip(
                              label: Text(
                                flavor,
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                                  color: isSelected
                                      ? Colors.white
                                      : (isDark ? Colors.white70 : const Color(0xFF334155)),
                                ),
                              ),
                              selected: isSelected,
                              selectedColor: AppColors.primaryRed,
                              backgroundColor: isDark ? const Color(0xFF1E293B) : Colors.white,
                              onSelected: (_) => setState(() => _selectedFlavors[idx] = flavor),
                            );
                          }).toList(),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 18),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton(
                  onPressed: () => Navigator.pop(context, null),
                  child: const Text('Cancel'),
                ),
                const SizedBox(width: 8),
                ElevatedButton.icon(
                  onPressed: () {
                    final parts = <String>[];
                    for (int i = 0; i < widget.customizableComponents.length; i++) {
                      final name = widget.customizableComponents[i]['item_name'] as String;
                      parts.add('$name: ${_selectedFlavors[i]}');
                    }
                    Navigator.pop(context, parts.join(', '));
                  },
                  icon: const Icon(Icons.check_rounded, size: 18),
                  label: const Text('Add Deal to Order'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primaryRed,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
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
