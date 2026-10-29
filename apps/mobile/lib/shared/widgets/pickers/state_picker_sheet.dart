import 'package:flutter/material.dart';

import 'package:frndu_mobile/core/theme/app_colors.dart';
import 'package:frndu_mobile/core/theme/app_text.dart';
import 'package:frndu_mobile/shared/widgets/icons/lucide_icon.dart';
import 'package:frndu_mobile/shared/widgets/inputs/frndu_input.dart';
import 'package:frndu_mobile/shared/widgets/sheets/frndu_sheet.dart';
import 'package:frndu_mobile/shared/widgets/text/ftext.dart';

/// One row of a single-select list sheet: a stable [id] and the [label] to show.
class PickerOption {
  const PickerOption({required this.id, required this.label});

  final String id;
  final String label;
}

/// Opens the state picker (06 State-Picker): search plus a single-select list; tapping a row
/// selects it and closes. Resolves to the chosen option, or null when dismissed.
Future<PickerOption?> showStatePickerSheet(
  BuildContext context, {
  required String title,
  required String searchHint,
  required String closeLabel,
  required List<PickerOption> options,
  String? selectedId,
  double initialScrollOffset = 0,
}) {
  return showFrnduSheet<PickerOption>(
    context,
    builder: (context) => StatePickerSheet(
      title: title,
      searchHint: searchHint,
      closeLabel: closeLabel,
      options: options,
      selectedId: selectedId,
      initialScrollOffset: initialScrollOffset,
      onSelect: (option) => Navigator.of(context).pop(option),
      onClose: () => Navigator.of(context).pop(),
    ),
  );
}

/// The state sheet (`state_sheet()`): it starts 256 px below the top of the screen; the H3
/// title 24 px from its top with a close button on the right, the search input at 70, then rows
/// of 52 from 138 (the 15/500 name at x 28 on the baseline 31, a radio at x 350; the selected row
/// on a Blue Tint plate and 15/600). The list ends above the home inset (or the keyboard).
class StatePickerSheet extends StatefulWidget {
  const StatePickerSheet({
    super.key,
    required this.title,
    required this.searchHint,
    required this.closeLabel,
    required this.options,
    required this.onSelect,
    required this.onClose,
    this.selectedId,
    this.initialScrollOffset = 0,
  });

  final String title;
  final String searchHint;
  final String closeLabel;
  final List<PickerOption> options;
  final String? selectedId;

  /// Where the list starts, so a sheet can open on the current choice (40.1 State-Sheet).
  final double initialScrollOffset;
  final ValueChanged<PickerOption> onSelect;
  final VoidCallback onClose;

  /// Distance from the top of the screen to the top of the sheet.
  static const double top = 256;
  static const double rowHeight = 52;

  @override
  State<StatePickerSheet> createState() => _StatePickerSheetState();
}

class _StatePickerSheetState extends State<StatePickerSheet> {
  final _query = TextEditingController();
  final _focus = FocusNode();
  late final _list = ScrollController(initialScrollOffset: widget.initialScrollOffset);

  @override
  void initState() {
    super.initState();
    _query.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _query.dispose();
    _focus.dispose();
    _list.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    final q = _query.text.trim().toLowerCase();
    final rows = q.isEmpty ? widget.options : widget.options.where((o) => o.label.toLowerCase().contains(q)).toList();
    final bottom = mq.viewInsets.bottom > mq.padding.bottom ? mq.viewInsets.bottom : mq.padding.bottom;

    return SizedBox(
      height: mq.size.height - StatePickerSheet.top,
      child: FrnduSheet(
        child: Stack(
          children: [
            Positioned(
              left: 24,
              right: 72,
              top: 24,
              child: FText(widget.title, style: AppText.h3, maxLines: 1, overflow: TextOverflow.ellipsis),
            ),
            Positioned(
              right: 12,
              top: 10,
              child: Semantics(
                button: true,
                label: widget.closeLabel,
                onTap: widget.onClose,
                excludeSemantics: true,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: widget.onClose,
                  child: const SizedBox.square(
                    dimension: 48,
                    child: Padding(
                      padding: EdgeInsets.all(12),
                      child: LucideIcon(LucideGlyph.x, color: AppColors.navy),
                    ),
                  ),
                ),
              ),
            ),
            Positioned(
              left: 24,
              right: 24,
              top: 70,
              child: FrnduTextInput(
                controller: _query,
                focusNode: _focus,
                hint: widget.searchHint,
                semanticLabel: widget.searchHint,
                leadingGlyph: LucideGlyph.search,
                textInputAction: TextInputAction.search,
              ),
            ),
            Positioned(
              left: 0,
              right: 0,
              top: 70 + FrnduInputBox.height + 12,
              bottom: bottom,
              child: MediaQuery.removePadding(
                context: context,
                removeTop: true,
                removeBottom: true,
                child: ListView.builder(
                  controller: _list,
                  itemCount: rows.length,
                  itemExtent: StatePickerSheet.rowHeight,
                  itemBuilder: (context, i) {
                    final o = rows[i];
                    return _StateRow(option: o, selected: o.id == widget.selectedId, onTap: () => widget.onSelect(o));
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StateRow extends StatelessWidget {
  const _StateRow({required this.option, required this.selected, required this.onTap});

  final PickerOption option;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final style = selected ? AppText.bodyMedium.copyWith(weight: FontWeight.w600) : AppText.bodyMedium;
    return Semantics(
      button: true,
      selected: selected,
      label: option.label,
      onTap: onTap,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Stack(
          children: [
            if (selected)
              Positioned(
                left: 12,
                right: 12,
                top: 2,
                height: 48,
                child: DecoratedBox(
                  decoration: BoxDecoration(color: AppColors.blueTint, borderRadius: BorderRadius.circular(16)),
                ),
              ),
            Positioned(
              left: 28,
              right: 64,
              top: 0,
              child: BaselineBox(
                baseline: 31,
                style: style,
                child: FText(option.label, style: style, maxLines: 1, overflow: TextOverflow.ellipsis),
              ),
            ),
            // Centered 40 px from the right edge (x 350 of 390), 26 px from the row top.
            Positioned(
              right: 28,
              top: 14,
              child: CustomPaint(
                size: const Size.square(24),
                painter: _RadioPainter(on: selected),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// `radio()`: a White 85% circle r 11 with a 2 px rim (Blue when on, Disabled Text when off) and,
/// when on, a Blue dot r 6.
class _RadioPainter extends CustomPainter {
  const _RadioPainter({required this.on});

  final bool on;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    canvas.drawCircle(c, 11, Paint()..color = AppColors.white.withValues(alpha: 0.85));
    canvas.drawCircle(
      c,
      11,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = on ? AppColors.blue : AppColors.disabledText,
    );
    if (on) canvas.drawCircle(c, 6, Paint()..color = AppColors.blue);
  }

  @override
  bool shouldRepaint(_RadioPainter old) => old.on != on;
}
