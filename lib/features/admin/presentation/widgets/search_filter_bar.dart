import 'package:flutter/material.dart';
import '../../../../core/theme/admin_text_styles.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/smart_nest_palette.dart';

class FilterOption {
  final String id;
  final String label;
  final int? count;

  const FilterOption({
    required this.id,
    required this.label,
    this.count,
  });
}

class SearchFilterBar extends StatelessWidget {
  final String searchHint;
  final TextEditingController searchController;
  final ValueChanged<String>? onSearchChanged;
  final VoidCallback? onClearSearch;
  final List<FilterOption> filterOptions;
  final String selectedFilterId;
  final ValueChanged<String>? onFilterSelected;
  final Widget? trailingAction;

  const SearchFilterBar({
    super.key,
    this.searchHint = 'Search records...',
    required this.searchController,
    this.onSearchChanged,
    this.onClearSearch,
    this.filterOptions = const [],
    this.selectedFilterId = '',
    this.onFilterSelected,
    this.trailingAction,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Container(
                height: 46,
                decoration: BoxDecoration(
                  color: context.palette.card,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: context.palette.border),
                  boxShadow:  [
                    BoxShadow(
                      color: context.palette.shadow,
                      blurRadius: 10,
                      offset: Offset(0, 3),
                    ),
                  ],
                ),
                child: TextField(
                  controller: searchController,
                  onChanged: onSearchChanged,
                  style: AdminTextStyles.body(fontSize: 14),
                  decoration: InputDecoration(
                    hintText: searchHint,
                    hintStyle: AdminTextStyles.caption(color: context.palette.textMuted),
                    prefixIcon:  Icon(
                      Icons.search_rounded,
                      color: context.palette.textSecondary,
                      size: 20,
                    ),
                    suffixIcon: searchController.text.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear_rounded, size: 18),
                            color: context.palette.textSecondary,
                            onPressed: () {
                              searchController.clear();
                              if (onClearSearch != null) {
                                onClearSearch!();
                              } else if (onSearchChanged != null) {
                                onSearchChanged!('');
                              }
                            },
                          )
                        : null,
                    border: InputBorder.none,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  ),
                ),
              ),
            ),
            if (trailingAction != null) ...[
              const SizedBox(width: 10),
              trailingAction!,
            ],
          ],
        ),
        if (filterOptions.isNotEmpty) ...[
          const SizedBox(height: 12),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: filterOptions.map((opt) {
                final isSelected = opt.id == selectedFilterId;
                return Padding(
                  padding: const EdgeInsets.only(right: 8.0),
                  child: FilterChip(
                    label: Text(
                      opt.count != null ? '${opt.label} (${opt.count})' : opt.label,
                      style: AdminTextStyles.badge(
                        color: isSelected ? Colors.white : context.palette.textSecondary,
                        fontSize: 12,
                      ),
                    ),
                    selected: isSelected,
                    onSelected: (_) => onFilterSelected?.call(opt.id),
                    backgroundColor: context.palette.card,
                    selectedColor: AppColors.skyBlueDark,
                    checkmarkColor: Colors.white,
                    showCheckmark: false,
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                      side: BorderSide(
                        color: isSelected ? AppColors.skyBlueDark : context.palette.border,
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
        ],
      ],
    );
  }
}
