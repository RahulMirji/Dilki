import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:frndu_mobile/core/routing/navigation.dart';
import 'package:frndu_mobile/core/session/session_controller.dart';
import 'package:frndu_mobile/core/session/session_info.dart';
import 'package:frndu_mobile/core/theme/app_colors.dart';
import 'package:frndu_mobile/features/safety/report/data/report_repository.dart';
import 'package:frndu_mobile/features/safety/report/report_sheet.dart';
import 'package:frndu_mobile/l10n/app_localizations.dart';
import 'package:frndu_mobile/shared/widgets/background/frndu_background.dart';
import 'package:frndu_mobile/shared/widgets/buttons/frndu_button.dart';
import 'package:frndu_mobile/shared/widgets/icons/lucide_icon.dart';
import 'package:frndu_mobile/shared/widgets/layout/center_state.dart';
import 'package:go_router/go_router.dart';

/// Route '39': the Report Sheet over a scrim. Params `host`, `user`, `call` or `chat` name what
/// is reported; `action=block` (16's Block) opens the same sheet, since every report blocks.
/// Close goes back; Done leaves for the home tab, because the screen behind shows a person who is
/// now blocked.
class ReportScreen extends ConsumerWidget {
  const ReportScreen({super.key, required this.params});

  final Map<String, String> params;

  void _back(BuildContext context, WidgetRef ref) {
    if (context.canPop()) {
      context.pop();
    } else {
      _home(context, ref);
    }
  }

  void _home(BuildContext context, WidgetRef ref) =>
      context.goScreen(ref.read(sessionProvider)?.role == UserRole.host ? '24' : '13');

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final subject = ReportSubject.fromParams(params);
    final l = AppLocalizations.of(context);
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: AppColors.cream,
        resizeToAvoidBottomInset: false,
        body: subject == null
            ? FrnduBackground(
                child: CenterState(
                  glyph: LucideGlyph.alertCircle,
                  title: l.reportMissingTitle,
                  body: l.reportMissingBody,
                  actions: [FrnduButton(label: l.reportGoBack, onPressed: () => _back(context, ref))],
                ),
              )
            : Stack(
                fit: StackFit.expand,
                children: [
                  const FrnduBackground(),
                  GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => _back(context, ref),
                    child: ColoredBox(color: AppColors.scrim),
                  ),
                  Align(
                    alignment: Alignment.bottomCenter,
                    child: ReportSheet(
                      subject: subject,
                      onClose: () => _back(context, ref),
                      onDone: () => _home(context, ref),
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}
