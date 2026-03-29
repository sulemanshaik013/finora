import 'package:flutter/material.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../domain/models/category.dart';
import '../../../service_locator.dart';

class TransactionFilterSheet extends StatefulWidget {
  final List<int>? initialCategories;
  final DateTimeRange? initialDateRange;
  final String? initialType;
  final Function(List<int>? categories, DateTimeRange? dateRange, String? type) onApply;

  const TransactionFilterSheet({
    super.key,
    this.initialCategories,
    this.initialDateRange,
    this.initialType,
    required this.onApply,
  });

  @override
  State<TransactionFilterSheet> createState() => _TransactionFilterSheetState();
}

class _TransactionFilterSheetState extends State<TransactionFilterSheet> {
  late List<int> _selectedCategories;
  late DateTimeRange? _selectedDateRange;
  late String _selectedType;
  
  List<Category> _allCategories = [];
  bool _isLoading = true;

  final List<Map<String, dynamic>> _datePresets = [
    {'label': 'Today', 'days': 0},
    {'label': 'Last 7 Days', 'days': 7},
    {'label': 'This Month', 'days': 30},
    {'label': 'This Year', 'days': 365},
    {'label': 'Custom Range', 'days': -1},
  ];

  @override
  void initState() {
    super.initState();
    _selectedCategories = widget.initialCategories ?? [];
    _selectedDateRange = widget.initialDateRange;
    _selectedType = widget.initialType ?? 'All';
    _loadCategories();
  }

  Future<void> _loadCategories() async {
    final categories = await ServiceLocator.categoryRepository.getAll();
    if (mounted) {
      setState(() {
        _allCategories = categories;
        _isLoading = false;
      });
    }
  }

  void _applyPreset(int days) async {
    if (days == -1) {
      final picked = await showDateRangePicker(
        context: context,
        firstDate: DateTime(2020),
        lastDate: DateTime.now(),
        initialDateRange: _selectedDateRange,
        builder: (context, child) {
          return Theme(
            data: Theme.of(context).copyWith(
              colorScheme: const ColorScheme.dark(
                primary: AppTheme.accentAmber,
                onPrimary: AppTheme.backgroundColor,
                surface: AppTheme.elevatedSurfaceColor,
                onSurface: AppTheme.textPrimary,
              ),
            ),
            child: child!,
          );
        },
      );
      if (picked != null) {
        setState(() => _selectedDateRange = picked);
      }
    } else {
      final now = DateTime.now();
      if (days == 0) {
        final today = DateTime(now.year, now.month, now.day);
        setState(() => _selectedDateRange = DateTimeRange(start: today, end: now));
      } else {
        setState(() => _selectedDateRange = DateTimeRange(
          start: now.subtract(Duration(days: days)),
          end: now,
        ));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: AppTheme.backgroundColor,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Filters', style: AppTextStyles.headingSmall),
              TextButton(
                onPressed: () {
                  setState(() {
                    _selectedCategories = [];
                    _selectedDateRange = null;
                    _selectedType = 'All';
                  });
                },
                child: Text('Reset', style: AppTextStyles.labelSmall.copyWith(color: AppTheme.accentAmber)),
              ),
            ],
          ),
          const SizedBox(height: 24),
          
          Text('TIME RANGE', style: AppTextStyles.labelSmall.copyWith(color: AppTheme.textMuted)),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: _datePresets.map((preset) {
              final days = preset['days'] as int;
              return ChoiceChip(
                label: Text(preset['label']),
                selected: false, // Not tracked individually as they result in DateRange
                onSelected: (_) => _applyPreset(days),
                backgroundColor: AppTheme.elevatedSurfaceColor,
                labelStyle: AppTextStyles.labelSmall.copyWith(color: AppTheme.textSecondary),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              );
            }).toList(),
          ),
          if (_selectedDateRange != null) ...[
            const SizedBox(height: 8),
            Text(
              'Selected: ${_selectedDateRange!.start.day}/${_selectedDateRange!.start.month} - ${_selectedDateRange!.end.day}/${_selectedDateRange!.end.month}',
              style: AppTextStyles.labelSmall.copyWith(color: AppTheme.accentAmber),
            ),
          ],
          
          const SizedBox(height: 24),
          Text('CATEGORIES', style: AppTextStyles.labelSmall.copyWith(color: AppTheme.textMuted)),
          const SizedBox(height: 12),
          _isLoading 
            ? const CircularProgressIndicator()
            : SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: _allCategories.map((cat) {
                    final isSelected = _selectedCategories.contains(cat.id);
                    return Padding(
                      padding: const EdgeInsets.only(right: 8.0),
                      child: FilterChip(
                        label: Text(cat.name),
                        selected: isSelected,
                        onSelected: (selected) {
                          setState(() {
                            if (selected) {
                              _selectedCategories.add(cat.id);
                            } else {
                              _selectedCategories.remove(cat.id);
                            }
                          });
                        },
                        selectedColor: cat.color.withOpacity(0.2),
                        backgroundColor: AppTheme.elevatedSurfaceColor,
                        labelStyle: AppTextStyles.labelSmall.copyWith(
                          color: isSelected ? cat.color : AppTheme.textSecondary,
                        ),
                        checkmarkColor: cat.color,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                    );
                  }).toList(),
                ),
              ),

          const SizedBox(height: 24),
          Text('TRANSACTION TYPE', style: AppTextStyles.labelSmall.copyWith(color: AppTheme.textMuted)),
          const SizedBox(height: 12),
          Row(
            children: ['All', 'Expenses', 'Income'].map((type) {
              final isSelected = _selectedType == type;
              return Padding(
                padding: const EdgeInsets.only(right: 8.0),
                child: ChoiceChip(
                  label: Text(type),
                  selected: isSelected,
                  onSelected: (selected) {
                    if (selected) setState(() => _selectedType = type);
                  },
                  selectedColor: AppTheme.accentAmber.withOpacity(0.2),
                  backgroundColor: AppTheme.elevatedSurfaceColor,
                  labelStyle: AppTextStyles.labelSmall.copyWith(
                    color: isSelected ? AppTheme.accentAmber : AppTheme.textSecondary,
                  ),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
              );
            }).toList(),
          ),

          const SizedBox(height: 32),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.accentAmber,
                foregroundColor: AppTheme.backgroundColor,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppTheme.chipRadius)),
              ),
              onPressed: () {
                widget.onApply(
                  _selectedCategories.isEmpty ? null : _selectedCategories,
                  _selectedDateRange,
                  _selectedType == 'All' ? null : _selectedType,
                );
                Navigator.pop(context);
              },
              child: const Text('Apply Filters', style: TextStyle(fontWeight: FontWeight.bold)),
            ),
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }
}
