import 'dart:async';

import 'package:dilki_mobile/core/app_providers.dart';
import 'package:dilki_mobile/features/safety/report/data/report_repository.dart';
import 'package:dilki_mobile/features/safety/report/report_controller.dart';
import 'package:dilki_mobile/features/safety/report/report_sheet_view.dart';
import 'package:dilki_mobile/shared/widgets/sheets/dilki_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Opens 39 as a sheet over the current screen. Completes with true once the report was filed
/// (the person is blocked then), false or null when it was closed without one.
Future<bool?> showReportSheet(BuildContext context, ReportSubject subject) => showDilkiSheet<bool>(
  context,
  builder: (sheetContext) => ReportSheet(
    subject: subject,
    onClose: () => Navigator.of(sheetContext).pop(false),
    onDone: () => Navigator.of(sheetContext).pop(true),
  ),
);

/// 39 Report Sheet with its state: the reason, the screenshot, the comment and the submit.
class ReportSheet extends ConsumerStatefulWidget {
  const ReportSheet({super.key, required this.subject, required this.onClose, required this.onDone});

  final ReportSubject subject;
  final VoidCallback onClose;

  /// Done of the success state.
  final VoidCallback onDone;

  @override
  ConsumerState<ReportSheet> createState() => _ReportSheetState();
}

class _ReportSheetState extends ConsumerState<ReportSheet> {
  final _comment = TextEditingController();
  final _commentFocus = FocusNode();

  ReportController get _ctrl => ref.read(reportControllerProvider(widget.subject).notifier);

  @override
  void initState() {
    super.initState();
    // A retained/recovered controller may already be loaded before this sheet mounts.
    _comment.text = ref.read(reportControllerProvider(widget.subject)).comment;
  }

  @override
  void dispose() {
    _comment.dispose();
    _commentFocus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(reportControllerProvider(widget.subject).select((state) => state.comment), (_, comment) {
      if (_comment.text.isEmpty && comment.isNotEmpty) _comment.text = comment;
    });
    final s = ref.watch(reportControllerProvider(widget.subject));
    return ReportSheetView(
      state: s,
      deviceOnline: isOnline(ref),
      commentController: _comment,
      commentFocus: _commentFocus,
      onClose: () {
        if (s.phase == ReportPhase.done) {
          unawaited(_ctrl.acknowledge());
          widget.onDone();
        } else {
          widget.onClose();
        }
      },
      onReason: _ctrl.setReason,
      onPickScreenshot: () => unawaited(_ctrl.pickScreenshot()),
      onRemoveScreenshot: _ctrl.removeScreenshot,
      onSubmit: () {
        _commentFocus.unfocus();
        unawaited(_ctrl.submit(_comment.text));
      },
      onRetryTarget: () => unawaited(_ctrl.loadTarget()),
      onDone: () {
        unawaited(_ctrl.acknowledge());
        widget.onDone();
      },
    );
  }
}
