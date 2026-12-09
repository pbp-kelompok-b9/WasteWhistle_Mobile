import 'package:material_ui/material_ui.dart';

import 'rewards_style.dart';

class RewardsCategoryChips extends StatelessWidget {
  const RewardsCategoryChips({
    super.key,
    required this.selected,
    required this.onSelected,
  });

  final String selected;
  final ValueChanged<String> onSelected;

  static const List<_CategoryOption> _categories = [
    _CategoryOption(value: '', label: 'Semua'),
    _CategoryOption(value: 'transportasi', label: 'Transportasi'),
    _CategoryOption(value: 'belanja', label: 'Belanja'),
    _CategoryOption(value: 'lingkungan', label: 'Lingkungan'),
    _CategoryOption(value: 'acara', label: 'Acara'),
    _CategoryOption(value: 'lainnya', label: 'Lainnya'),
  ];

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 7,
      runSpacing: 8,
      children: [
        for (final category in _categories)
          _CategoryChip(
            label: category.label,
            selected: selected == category.value,
            onTap: () => onSelected(category.value),
          ),
      ],
    );
  }
}

class _CategoryOption {
  const _CategoryOption({required this.value, required this.label});

  final String value;
  final String label;
}

class _CategoryChip extends StatelessWidget {
  const _CategoryChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? RewardsColors.green700 : Colors.white,
      shape: StadiumBorder(
        side: BorderSide(
          color: selected ? RewardsColors.green700 : RewardsColors.mintBorder,
        ),
      ),
      child: InkWell(
        onTap: onTap,
        customBorder: const StadiumBorder(),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 7.5),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: selected ? Colors.white : RewardsColors.green900,
            ),
          ),
        ),
      ),
    );
  }
}

class RewardsMaxPointsFilter extends StatelessWidget {
  const RewardsMaxPointsFilter({
    super.key,
    required this.controller,
    required this.onApply,
  });

  final TextEditingController controller;
  final VoidCallback onApply;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const Text(
          'Maks. poin',
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: RewardsColors.ink,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Container(
            height: 38,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: RewardsColors.border),
            ),
            child: TextField(
              controller: controller,
              keyboardType: TextInputType.number,
              textAlign: TextAlign.center,
              textInputAction: TextInputAction.done,
              onSubmitted: (_) => onApply(),
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: RewardsColors.ink,
              ),
              decoration: const InputDecoration(
                isDense: true,
                border: InputBorder.none,
                hintText: 'ex: 300',
                hintStyle: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w400,
                  color: RewardsColors.muted,
                ),
                contentPadding: EdgeInsets.symmetric(
                  horizontal: 8,
                  vertical: 8,
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: 8),
        SizedBox(
          height: 38,
          child: OutlinedButton(
            onPressed: onApply,
            style: OutlinedButton.styleFrom(
              backgroundColor: Colors.white,
              foregroundColor: RewardsColors.green900,
              side: const BorderSide(color: RewardsColors.mintBorder),
              padding: const EdgeInsets.symmetric(horizontal: 14),
              minimumSize: const Size(0, 38),
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(999),
              ),
              textStyle: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
            child: const Text('Terapkan'),
          ),
        ),
      ],
    );
  }
}
