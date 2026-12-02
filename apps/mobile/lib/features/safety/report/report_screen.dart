import 'dart:async';

import 'package:dilki_mobile/core/app_providers.dart';
import 'package:dilki_mobile/core/routing/navigation.dart';
import 'package:dilki_mobile/core/session/session_controller.dart';
import 'package:dilki_mobile/core/session/session_routes.dart';
import 'package:dilki_mobile/core/theme/app_colors.dart';
import 'package:dilki_mobile/features/safety/report/block_controller.dart';
import 'package:dilki_mobile/features/safety/report/block_view.dart';
import 'package:dilki_mobile/features/safety/report/data/report_repository.dart';
import 'package:dilki_mobile/features/safety/report/report_controller.dart';
import 'package:dilki_mobile/features/safety/report/report_sheet.dart';
import 'package:dilki_mobile/l10n/app_localizations.dart';
import 'package:dilki_mobile/shared/widgets/background/dilki_background.dart';
import 'package:dilki_mobile/shared/widgets/buttons/dilki_button.dart';
import 'package:dilki_mobile/shared/widgets/icons/lucide_icon.dart';
import 'package:dilki_mobile/shared/widgets/layout/center_state.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// Route '39': the Report Sheet over a scrim. Params `call`, `chat`, `host` or `user` name what
/// is reported. `action=block` (16's Block) asks to confirm a block instead: no reason and no
/// report are needed to block someone. A report still blocks the person.
///
/// Close (the X, the scrim, system back) goes back with no result. Once the report is filed or
/// the block went through, all of them do what Done does: a call report pops with `true`, so
/// 19/20 end the call first; anything else leaves for the home tab, because the screen behind
/// shows a person who is now blocked.
class ReportScreen extends ConsumerWidget {
  const ReportScreen({super.key, required this.params});

  final Map<String, String> params;

  bool get _blockOnly => params['action'] == 'block';

  bool _finished(WidgetRef ref, ReportSubject subject) => _blockOnly
      ? ref.read(blockControllerProvider(subject)).phase == BlockPhase.done
      : ref.read(reportControllerProvider(subject)).phase == ReportPhase.done;

  void _back(BuildContext context, WidgetRef ref, ReportSubject? subject) {
    if (subject != null && _finished(ref, subject)) {
      _done(context, ref, subject);
    } else if (context.canPop()) {
      context.pop();
    } else {
      _home(context, ref);
    }
  }

  void _done(BuildContext context, WidgetRef ref, ReportSubject subject) {
    if (!_blockOnly) unawaited(ref.read(reportControllerProvider(subject).notifier).acknowledge());
    if (subject.kind == ReportContextKind.call && context.canPop()) {
      context.pop(true);
    } else {
      _home(context, ref);
    }
  }

  void _home(BuildContext context, WidgetRef ref) =>
      context.goScreen(isApprovedHostOrNull(ref.read(sessionProvider)) ? '24' : '13');

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final subject = ReportSubject.fromParams(params);
    final l = AppLocalizations.of(context);
    final filed =
        subject != null &&
        (_blockOnly
            ? ref.watch(blockControllerProvider(subject).select((s) => s.phase == BlockPhase.done))
            : ref.watch(reportControllerProvider(subject).select((s) => s.phase == ReportPhase.done)));
    if (_blockOnly && subject != null) {
      // The block went through: leave the blocked person's screen at once.
      ref.listen(blockControllerProvider(subject).select((s) => s.phase), (previous, next) {
        if (next == BlockPhase.done && previous != BlockPhase.done) _done(context, ref, subject);
      });
    }
    return PopScope(
      // After the report is filed, system back is Done too.
      canPop: !filed,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && subject != null) _done(context, ref, subject);
      },
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.light,
        child: Scaffold(
          backgroundColor: AppColors.cream,
          resizeToAvoidBottomInset: false,
          body: subject == null
              ? DilkiBackground(
                  child: CenterState(
                    glyph: LucideGlyph.alertCircle,
                    title: l.reportMissingTitle,
                    body: l.reportMissingBody,
                    actions: [DilkiButton(label: l.reportGoBack, onPressed: () => _back(context, ref, null))],
                  ),
                )
              : Stack(
                  fit: StackFit.expand,
                  children: [
                    const DilkiBackground(),
                    GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => _back(context, ref, subject),
                      child: ColoredBox(color: AppColors.scrim),
                    ),
                    if (_blockOnly)
                      _BlockConfirm(subject: subject, onCancel: () => _back(context, ref, subject))
                    else
                      Align(
                        alignment: Alignment.bottomCenter,
                        child: ReportSheet(
                          subject: subject,
                          onClose: () => _back(context, ref, subject),
                          onDone: () => _done(context, ref, subject),
                        ),
                      ),
                  ],
                ),
        ),
      ),
    );
  }
}

class _BlockConfirm extends ConsumerWidget {
  const _BlockConfirm({required this.subject, required this.onCancel});

  final ReportSubject subject;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = blockControllerProvider(subject);
    return BlockConfirmView(
      state: ref.watch(provider),
      deviceOnline: isOnline(ref),
      onConfirm: () => unawaited(ref.read(provider.notifier).block()),
      onCancel: onCancel,
      onRetryTarget: () => unawaited(ref.read(provider.notifier).loadTarget()),
    );
  }
}
