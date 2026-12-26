import 'package:flutter/material.dart';

import '../../domain/field_def.dart';
import '../../domain/floor_group.dart';

/// طبقه‌ها: فقط طبقه‌هایی که اضافه شدن دیده می‌شن، بقیه با یه دکمه اضافه می‌شن.
class FloorGroup extends StatelessWidget {
  const FloorGroup({
    super.key,
    required this.floors,
    required this.isOpen,
    required this.buildField,
    required this.onAdd,
    required this.onRemove,
  });

  final List<FloorPair> floors;
  final bool Function(FloorPair) isOpen;
  final Widget Function(FieldDef) buildField;
  final ValueChanged<FloorPair> onAdd;
  final ValueChanged<FloorPair> onRemove;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final closed = floors.where((f) => !isOpen(f)).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final floor in floors.where(isOpen))
          Card(
            key: ValueKey('floor_${floor.suffix}'),
            margin: const EdgeInsets.only(bottom: 12),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
              child: Column(
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(floor.title, style: theme.textTheme.titleSmall),
                      ),
                      IconButton(
                        key: ValueKey('delete_floor_${floor.suffix}'),
                        tooltip: 'حذف طبقه',
                        icon: const Icon(Icons.close),
                        onPressed: () => onRemove(floor),
                      ),
                    ],
                  ),
                  buildField(floor.use),
                  buildField(floor.count),
                ],
              ),
            ),
          ),
        if (closed.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                for (final floor in closed)
                  ActionChip(
                    key: ValueKey('add_floor_${floor.suffix}'),
                    avatar: const Icon(Icons.add, size: 18),
                    label: Text(floor.title),
                    onPressed: () => onAdd(floor),
                  ),
              ],
            ),
          ),
      ],
    );
  }
}
