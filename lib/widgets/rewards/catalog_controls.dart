import 'package:material_ui/material_ui.dart';

import 'rewards_style.dart';

class RewardsCatalogHeader extends StatelessWidget {
  const RewardsCatalogHeader({super.key, required this.countLabel});

  final String countLabel;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const Expanded(
          child: Text(
            'PILIH KATEGORI',
            style: TextStyle(
              fontSize: 9,
              fontWeight: FontWeight.w800,
              letterSpacing: 1.05,
              color: RewardsColors.muted,
            ),
          ),
        ),
        Text(
          countLabel,
          style: const TextStyle(
            fontSize: 9.5,
            fontWeight: FontWeight.w600,
            color: RewardsColors.muted,
          ),
        ),
      ],
    );
  }
}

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
    _CategoryOption(value: 'belanja', label: 'Voucher Belanja'),
    _CategoryOption(value: 'lingkungan', label: 'Aksi Hijau'),
    _CategoryOption(value: 'transportasi', label: 'Transportasi'),
    _CategoryOption(value: 'acara', label: 'Acara'),
    _CategoryOption(value: 'lainnya', label: 'Lainnya'),
  ];

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          for (var index = 0; index < _categories.length; index++) ...[
            if (index > 0) const SizedBox(width: 7),
            _CategoryChip(
              label: _categories[index].label,
              selected: selected == _categories[index].value,
              onTap: () => onSelected(_categories[index].value),
            ),
          ],
        ],
      ),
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
          color: selected
              ? RewardsColors.green700
              : RewardsColors.mintBorder,
        ),
      ),
      child: InkWell(
        onTap: onTap,
        customBorder: const StadiumBorder(),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w700,
              color: selected ? Colors.white : RewardsColors.green900,
            ),
          ),
        ),
      ),
    );
  }
}

class RewardsSearchFilters extends StatelessWidget {
  const RewardsSearchFilters({
    super.key,
    required this.searchController,
    required this.maxPointsController,
    required this.onSearchChanged,
    required this.onMaxPointsChanged,
  });

  final TextEditingController searchController;
  final TextEditingController maxPointsController;
  final ValueChanged<String> onSearchChanged;
  final ValueChanged<String> onMaxPointsChanged;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Container(
            height: 40,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: RewardsColors.border),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.search,
                  size: 17,
                  color: RewardsColors.muted,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: TextField(
                    controller: searchController,
                    onChanged: onSearchChanged,
                    textInputAction: TextInputAction.search,
                    style: const TextStyle(
                      fontSize: 11,
                      color: RewardsColors.ink,
                    ),
                    decoration: const InputDecoration(
                      isDense: true,
                      border: InputBorder.none,
                      hintText: 'Cari voucher...',
                      hintStyle: TextStyle(
                        fontSize: 11,
                        color: RewardsColors.muted,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 8),
        Container(
          height: 40,
          padding: const EdgeInsets.only(left: 10, right: 6),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: RewardsColors.border),
          ),
          child: Row(
            children: [
              const Text(
                'Maks',
                style: TextStyle(
                  fontSize: 10,
                  color: RewardsColors.muted,
                ),
              ),
              const SizedBox(width: 5),
              SizedBox(
                width: 50,
                child: TextField(
                  controller: maxPointsController,
                  onChanged: onMaxPointsChanged,
                  keyboardType: TextInputType.number,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: RewardsColors.ink,
                  ),
                  decoration: const InputDecoration(
                    isDense: true,
                    border: InputBorder.none,
                    hintText: '500',
                    hintStyle: TextStyle(
                      fontSize: 11,
                      color: RewardsColors.muted,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
