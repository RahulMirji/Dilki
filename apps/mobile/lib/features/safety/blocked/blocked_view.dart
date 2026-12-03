import 'package:dilki_mobile/core/network/app_failure.dart';
import 'package:dilki_mobile/core/theme/app_colors.dart';
import 'package:dilki_mobile/core/theme/app_text.dart';
import 'package:dilki_mobile/features/hosts/widgets/host_bits.dart';
import 'package:dilki_mobile/features/safety/blocked/blocked_controller.dart';
import 'package:dilki_mobile/features/safety/data/blocks_repository.dart';
import 'package:dilki_mobile/l10n/app_localizations.dart';
import 'package:dilki_mobile/shared/widgets/avatar/avatar.dart';
import 'package:dilki_mobile/shared/widgets/background/dilki_background.dart';
import 'package:dilki_mobile/shared/widgets/buttons/dilki_button.dart';
import 'package:dilki_mobile/shared/widgets/dialogs/dilki_dialog.dart';
import 'package:dilki_mobile/shared/widgets/feedback/dilki_toast.dart';
import 'package:dilki_mobile/shared/widgets/feedback/failure_state_card.dart';
import 'package:dilki_mobile/shared/widgets/feedback/skeleton.dart';
import 'package:dilki_mobile/shared/widgets/feedback/spinner.dart';
import 'package:dilki_mobile/shared/widgets/icons/lucide_icon.dart';
import 'package:dilki_mobile/shared/widgets/layout/empty_state.dart';
import 'package:dilki_mobile/shared/widgets/navigation/top_bar.dart';
import 'package:dilki_mobile/shared/widgets/surfaces/glass.dart';
import 'package:dilki_mobile/shared/widgets/text/ftext.dart';
import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart';

/// A toast over the list: [message] with [glyph].
typedef BlockedToast = ({String message, LucideGlyph glyph});

/// 41 Blocked Users, drawn from one state: the rows with their Unblock pill and the note, or the
/// loading rows, the empty state, or the error state. Content scrolls under the top bar.
class BlockedView extends StatelessWidget {
  const BlockedView({
    super.key,
    required this.state,
    required this.onBack,
    required this.onUnblock,
    this.onNearEnd,
    required this.onRetry,
    this.toast,
    this.deviceOnline = true,
  });

  final BlockedState state;
  final bool deviceOnline;
  final VoidCallback onBack;
  final ValueChanged<BlockedUser> onUnblock;

  /// The end of the list is near: the next page of `GET /blocks`.
  final VoidCallback? onNearEnd;
  final VoidCallback onRetry;
  final BlockedToast? toast;

  static const _contentTop = 103.0;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final toast = this.toast;
    return DilkiBackground(
      child: Stack(
        children: [
          Positioned.fill(
            top: _contentTop,
            child: ClipRect(
              child: switch (state) {
                BlockedLoaded(:final items, :final busy, :final loadingMore, :final failure)
                    when items.isNotEmpty || failure != null =>
                  _List(
                    items: items,
                    recovery: failure == null
                        ? null
                        : FailureStateCard(
                            title: l.blockedErrorTitle,
                            failure: failure,
                            online: deviceOnline,
                            onRetry: onRetry,
                            retryLabel: l.blockedRetry,
                            compact: true,
                          ),
                    busy: busy,
                    loadingMore: loadingMore,
                    onUnblock: onUnblock,
                    onNearEnd: onNearEnd,
                  ),
                BlockedLoaded() => _centered(
                  // `empty_state(360)`: the disc's top at 320.
                  top: 320 - _contentTop,
                  child: EmptyState(glyph: LucideGlyph.userX, title: l.blockedEmptyTitle, body: l.blockedEmptyBody),
                ),
                BlockedLoading() => Semantics(label: l.blockedLoading, child: const _LoadingRows()),
                BlockedFailed(:final offline, :final failure) => FailureStateRegion(
                  child: FailureStateCard(
                    title: l.blockedErrorTitle,
                    fallbackBody: l.blockedErrorBody,
                    failure: failure ?? (offline ? const NetworkFailure() : null),
                    online: deviceOnline,
                    onRetry: onRetry,
                    retryLabel: l.blockedRetry,
                    onBack: onBack,
                  ),
                ),
              },
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            top: MediaQuery.paddingOf(context).top,
            child: DilkiTopBar(
              title: l.blockedTitle,
              leading: TopBarButton(glyph: LucideGlyph.arrowLeft, onTap: onBack, semanticLabel: l.back),
            ),
          ),
          if (toast != null)
            Positioned(
              left: 24,
              right: 24,
              bottom: MediaQuery.paddingOf(context).bottom + 24,
              child: DilkiToast(message: toast.message, glyph: toast.glyph),
            ),
        ],
      ),
    );
  }

  static Widget _centered({required double top, required Widget child}) =>
      SingleChildScrollView(padding: EdgeInsets.fromLTRB(24, top, 24, 24), child: child);
}

class _List extends StatelessWidget {
  const _List({
    required this.items,
    required this.busy,
    required this.loadingMore,
    required this.onUnblock,
    required this.onNearEnd,
    this.recovery,
  });

  final List<BlockedUser> items;
  final Widget? recovery;
  final Set<String> busy;
  final bool loadingMore;
  final ValueChanged<BlockedUser> onUnblock;
  final VoidCallback? onNearEnd;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final date = DateFormat('d MMM y', Localizations.localeOf(context).toLanguageTag());
    final nearEnd = onNearEnd;
    final list = SingleChildScrollView(
      padding: const EdgeInsets.only(top: 12, bottom: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (recovery != null) ...[recovery!, const SizedBox(height: 16)],
          for (final user in items)
            _Row(
              user: user,
              since: l.blockedSince(date.format(user.blockedAt.toLocal())),
              busy: busy.contains(user.userId),
              onUnblock: () => onUnblock(user),
            ),
          if (loadingMore)
            Semantics(
              liveRegion: true,
              label: l.blockedLoading,
              child: const SizedBox(
                height: 48,
                child: Center(child: DilkiSpinner(color: AppColors.blue, radius: 10)),
              ),
            ),
          // `text(24, y + 16, ..., 'notice')` under the last row. The frame's first line is 345 px
          // wide (the generator wraps by an estimate), so the block gets 3 px of the right margin.
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 16, 21, 0),
            child: FText(l.blockedNote, style: AppText.notice),
          ),
        ],
      ),
    );
    if (nearEnd == null) return list;
    return NotificationListener<ScrollNotification>(
      onNotification: (n) {
        if (n.depth == 0 && n.metrics.maxScrollExtent - n.metrics.pixels < 400) nearEnd();
        return false;
      },
      child: list,
    );
  }
}

/// `list_row()` of a blocked person: a frosted tile (x 12, 8 px shorter than the 72 px slot), the
/// 48 px avatar, the name on the baseline 32, the block date on 51, and the Unblock pill.
class _Row extends StatelessWidget {
  const _Row({required this.user, required this.since, required this.busy, required this.onUnblock});

  final BlockedUser user;
  final String since;
  final bool busy;
  final VoidCallback onUnblock;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final avatar = user.avatarUrl;
    final initial = user.displayName.characters.first.toUpperCase();
    return SizedBox(
      height: 72,
      child: Stack(
        children: [
          const Positioned(left: 12, right: 12, top: 4, bottom: 4, child: Glass(radius: 20, shadow: false)),
          Positioned(
            left: 24,
            top: 12,
            child: DilkiAvatar(size: 48, initial: initial, image: avatar == null ? null : NetworkImage(avatar)),
          ),
          // The name and the date read as one item; the Unblock button stays its own target.
          Positioned(
            left: 84,
            right: 112,
            top: 0,
            bottom: 0,
            child: MergeSemantics(
              child: Stack(
                children: [
                  Positioned(
                    left: 0,
                    right: 0,
                    top: 0,
                    child: LineText(user.displayName, style: AppText.bodyMedium, baseline: 32),
                  ),
                  Positioned(left: 0, right: 0, top: 0, child: LineText(since, style: AppText.caption, baseline: 51)),
                ],
              ),
            ),
          ),
          // A 48 px target around the 32 px pill (pill at y 20, x from 288 to the right edge at 366).
          Positioned(
            right: 20,
            top: 12,
            height: 48,
            child: Tap(
              label: l.blockedUnblockLabel(user.displayName),
              onTap: busy ? null : onUnblock,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
                child: _UnblockPill(label: l.blockedUnblock, busy: busy),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// The 32 px White pill with a 1 px Border rim and the 13/600 Blue label 13 px from each side
/// (the frame's 78 px pill around this font's 52 px label).
class _UnblockPill extends StatelessWidget {
  const _UnblockPill({required this.label, required this.busy});

  final String label;
  final bool busy;

  static const _style = FStyle(size: 13, weight: FontWeight.w600, lineHeight: 18, color: AppColors.blue);

  @override
  Widget build(BuildContext context) => CustomPaint(
    painter: const _PillPainter(),
    child: SizedBox(
      height: 32,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 13),
        child: Stack(
          alignment: Alignment.topCenter,
          children: [
            // The label keeps its width while busy so the pill does not jump.
            Opacity(
              opacity: busy ? 0 : 1,
              child: BaselineBox(
                baseline: 21,
                style: _style,
                child: FText(label, style: _style, maxLines: 1),
              ),
            ),
            if (busy)
              const Positioned.fill(
                child: Center(child: DilkiSpinner(color: AppColors.blue, radius: 7)),
              ),
          ],
        ),
      ),
    ),
  );
}

class _PillPainter extends CustomPainter {
  const _PillPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final rrect = RRect.fromRectAndRadius(Offset.zero & size, Radius.circular(size.height / 2));
    canvas
      ..drawRRect(rrect, Paint()..color = AppColors.white)
      ..drawRRect(
        rrect,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1
          ..color = AppColors.border,
      );
  }

  @override
  bool shouldRepaint(_PillPainter oldDelegate) => false;
}

/// `skeleton_rows(115, 4)`: a 48 px disc and three bars per 72 px row.
class _LoadingRows extends StatelessWidget {
  const _LoadingRows();

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 12),
    child: Column(
      children: [
        for (var i = 0; i < 4; i++)
          const SizedBox(
            height: 72,
            child: Stack(
              children: [
                Positioned(left: 24, top: 12, child: Skeleton(width: 48, height: 48, radius: 24)),
                Positioned(left: 84, top: 22, child: Skeleton(width: 150, height: 12)),
                Positioned(left: 84, top: 40, child: Skeleton(width: 100, height: 10)),
                // The value bar ends 24 px from the right edge (x 306..366 of the frame).
                Positioned(right: 24, top: 28, child: Skeleton(width: 60, height: 14)),
              ],
            ),
          ),
      ],
    ),
  );
}

/// 41 Unblock-Dialog: the confirm step before `DELETE /blocks/{id}`.
class UnblockDialog extends StatelessWidget {
  const UnblockDialog({super.key, required this.name, required this.onConfirm, required this.onCancel});

  final String name;
  final VoidCallback onConfirm;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return DilkiDialog(
      icon: LucideGlyph.userX,
      title: l.blockedConfirmTitle(name),
      body: l.blockedConfirmBody,
      actions: [
        DilkiButton(label: l.blockedUnblock, onPressed: onConfirm),
        DilkiButton(label: l.blockedCancel, kind: DilkiButtonKind.ghost, onPressed: onCancel),
      ],
    );
  }
}
