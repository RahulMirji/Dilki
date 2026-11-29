import 'package:dilki_mobile/core/theme/app_text.dart';
import 'package:dilki_mobile/core/theme/host_dashboard_theme.dart';
import 'package:dilki_mobile/l10n/app_localizations.dart';
import 'package:dilki_mobile/shared/widgets/avatar/avatar.dart';
import 'package:dilki_mobile/shared/widgets/background/dilki_background.dart';
import 'package:dilki_mobile/shared/widgets/feedback/skeleton.dart';
import 'package:dilki_mobile/shared/widgets/feedback/spinner.dart';
import 'package:dilki_mobile/shared/widgets/icons/lucide_icon.dart';
import 'package:dilki_mobile/shared/widgets/navigation/bottom_nav.dart';
import 'package:dilki_mobile/shared/widgets/navigation/top_bar.dart';
import 'package:dilki_mobile/shared/widgets/text/ftext.dart';
import 'package:flutter/material.dart';

String? profileText(String? value) => value == null || value.trim().isEmpty ? null : value;

abstract final class ProfileText {
  static const name = FStyle(size: 24, weight: FontWeight.w700, lineHeight: 32, color: HostDashboardColors.ink);
  static const title = FStyle(size: 17, weight: FontWeight.w700, lineHeight: 24, color: HostDashboardColors.ink);
  static const value = FStyle(size: 15, weight: FontWeight.w600, lineHeight: 22, color: HostDashboardColors.ink);
  static const caption = FStyle(size: 12, weight: FontWeight.w500, lineHeight: 19, color: HostDashboardColors.slate);
}

/// One continuous canvas and measured scrolling for either Profile tab.
class ProfilePage extends StatelessWidget {
  const ProfilePage({
    super.key,
    required this.title,
    required this.children,
    this.controller,
    this.onBack,
    this.tabRoot = true,
  });
  final String title;
  final List<Widget> children;
  final ScrollController? controller;
  final VoidCallback? onBack;
  final bool tabRoot;

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final l = AppLocalizations.of(context);
    return DilkiBackground.dashboard(
      child: Material(
        type: MaterialType.transparency,
        child: SafeArea(
          bottom: false,
          child: Column(
            children: [
              DilkiTopBar(
                largeTitle: title,
                leading: onBack == null
                    ? null
                    : TopBarButton(glyph: LucideGlyph.arrowLeft, onTap: onBack, semanticLabel: l.back),
              ),
              Expanded(
                child: SingleChildScrollView(
                  controller: controller,
                  keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                  physics: const ClampingScrollPhysics(),
                  padding: EdgeInsets.fromLTRB(
                    20,
                    12,
                    20,
                    media.viewInsets.bottom > 0
                        ? media.viewInsets.bottom + 24
                        : (tabRoot ? DilkiBottomNav.occupiedHeight(media.padding.bottom) : media.padding.bottom) + 24,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (var i = 0; i < children.length; i++) ...[
                        children[i],
                        if (i != children.length - 1) const SizedBox(height: 22),
                      ],
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class ProfileCard extends StatelessWidget {
  const ProfileCard({super.key, required this.child, this.padding = const EdgeInsets.all(20), this.highlight = false});
  final Widget child;
  final EdgeInsetsGeometry padding;
  final bool highlight;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: HostDashboardColors.white.withValues(alpha: 0.82),
      gradient: highlight
          ? const LinearGradient(
              colors: [HostDashboardColors.white, HostDashboardColors.lavender],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            )
          : null,
      borderRadius: BorderRadius.circular(24),
      border: Border.all(color: HostDashboardColors.white, width: 1.3),
      boxShadow: [
        BoxShadow(color: HostDashboardColors.ink.withValues(alpha: 0.035), blurRadius: 24, offset: const Offset(0, 9)),
      ],
    ),
    child: Padding(padding: padding, child: child),
  );
}

class ProfileSection extends StatelessWidget {
  const ProfileSection({super.key, required this.title, required this.child, this.action});
  final String title;
  final Widget child;
  final Widget? action;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Padding(
        padding: const EdgeInsets.only(left: 6, right: 6, bottom: 10),
        child: Row(
          children: [
            Expanded(
              child: Semantics(header: true, child: FText(title, style: ProfileText.title)),
            ),
            ?action,
          ],
        ),
      ),
      child,
    ],
  );
}

class ProfileValue extends StatelessWidget {
  const ProfileValue(this.value, {super.key, this.style = ProfileText.value, this.align = TextAlign.start});
  final String? value;
  final FStyle style;
  final TextAlign align;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final text = profileText(value);
    return FText(
      text ?? l.dashMetricUnavailable,
      style: style,
      align: align,
      semanticsLabel: text == null ? l.profileValueUnavailable : null,
    );
  }
}

class ProfileIconTile extends StatelessWidget {
  const ProfileIconTile(this.glyph, {super.key, this.color = HostDashboardColors.blue, this.size = 38});
  final LucideGlyph glyph;
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(color: color.withValues(alpha: 0.075), borderRadius: BorderRadius.circular(12)),
    child: Center(
      child: LucideIcon(glyph, color: color, size: size * 0.53),
    ),
  );
}

/// Circular edit action, or a Save check that fills blue for a changed draft.
class ProfileEditButton extends StatelessWidget {
  const ProfileEditButton({
    super.key,
    this.changed = false,
    this.saveMode = false,
    this.saving = false,
    this.canSave = false,
    this.onEdit,
    this.onSave,
  });

  static const filledKey = ValueKey('profile-save-check');
  final bool changed;
  final bool saveMode;
  final bool saving;
  final bool canSave;
  final VoidCallback? onEdit;
  final VoidCallback? onSave;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    if (!saveMode) {
      return TopBarButton(
        glyph: LucideGlyph.pencil,
        semanticLabel: l.settingsEditProfile,
        onTap: onEdit,
        color: HostDashboardColors.blue,
      );
    }
    if (!changed && !saving) {
      return TopBarButton(
        glyph: LucideGlyph.check,
        semanticLabel: l.editProfileSave,
        onTap: null,
        color: HostDashboardColors.slate.withValues(alpha: 0.5),
      );
    }
    final onTap = canSave && !saving ? onSave : null;
    return Semantics(
      button: true,
      enabled: onTap != null,
      label: l.editProfileSave,
      excludeSemantics: true,
      onTap: onTap,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: SizedBox.square(
          dimension: 48,
          child: Center(
            child: DecoratedBox(
              key: filledKey,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: HostDashboardColors.blue,
                border: Border.all(color: HostDashboardColors.white.withValues(alpha: 0.45)),
              ),
              child: SizedBox.square(
                dimension: 44,
                child: Center(
                  child: saving
                      ? const DilkiSpinner(radius: 9, color: HostDashboardColors.white)
                      : const LucideIcon(LucideGlyph.check, size: 24, color: HostDashboardColors.white),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class ProfileIdentityCard extends StatelessWidget {
  const ProfileIdentityCard({
    super.key,
    this.name,
    this.image,
    this.loading = false,
    this.onEdit,
    this.host = false,
    this.compact = false,
  });
  static const editKey = ValueKey('profile-edit-pencil');
  static const nameKey = ValueKey('profile-display-name');
  final String? name;
  final ImageProvider? image;
  final bool loading;
  final VoidCallback? onEdit;
  final bool host;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return ProfileCard(
      highlight: true,
      padding: EdgeInsets.all(compact ? 16 : 20),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: HostDashboardColors.white,
              shape: BoxShape.circle,
              border: Border.all(color: HostDashboardColors.lavender, width: 2),
            ),
            child: loading
                ? Skeleton(width: compact ? 56 : 68, height: compact ? 56 : 68, radius: compact ? 28 : 34)
                : image == null
                ? compact
                      ? const DilkiAvatar(size: 56)
                      : const SizedBox.square(
                          dimension: 68,
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              LucideIcon(LucideGlyph.user, color: HostDashboardColors.slate, size: 27),
                              ProfileValue(null, style: ProfileText.caption),
                            ],
                          ),
                        )
                : DilkiAvatar(size: compact ? 56 : 68, image: image),
          ),
          SizedBox(width: compact ? 12 : 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (loading)
                  Semantics(
                    label: l.settingsLoading,
                    liveRegion: true,
                    child: SizedBox(
                      height: MediaQuery.textScalerOf(context).scale(ProfileText.caption.lineHeight),
                      child: const Align(
                        alignment: AlignmentDirectional.centerStart,
                        child: FractionallySizedBox(widthFactor: 0.7, child: Skeleton(height: 12)),
                      ),
                    ),
                  )
                else
                  FText(host ? l.profileHostAccount : l.profileUserAccount, style: ProfileText.caption),
                const SizedBox(height: 3),
                if (loading)
                  SizedBox(
                    height: MediaQuery.textScalerOf(context).scale(ProfileText.name.lineHeight),
                    child: const Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: FractionallySizedBox(widthFactor: 0.9, child: Skeleton(height: 24)),
                    ),
                  )
                else
                  ProfileValue(name, key: nameKey, style: compact ? HostDashboardText.today : ProfileText.name),
              ],
            ),
          ),
          const SizedBox(width: 8),
          ProfileEditButton(key: editKey, onEdit: onEdit),
        ],
      ),
    );
  }
}

class ProfileActionRow extends StatelessWidget {
  const ProfileActionRow({
    super.key,
    required this.label,
    required this.glyph,
    this.value,
    this.onTap,
    this.color = HostDashboardColors.ink,
    this.compact = false,
    this.last = false,
  });
  final String label;
  final LucideGlyph glyph;
  final String? value;
  final VoidCallback? onTap;
  final Color color;
  final bool compact;
  final bool last;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    enabled: onTap != null,
    label: [label, ?value].join(', '),
    hint: onTap == null ? AppLocalizations.of(context).profileValueUnavailable : null,
    excludeSemantics: true,
    onTap: onTap,
    child: GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        constraints: BoxConstraints(minHeight: compact ? 48 : 62),
        padding: EdgeInsets.symmetric(horizontal: compact ? 12 : 16, vertical: 10),
        decoration: BoxDecoration(
          color: compact ? HostDashboardColors.white.withValues(alpha: 0.75) : null,
          borderRadius: compact ? BorderRadius.circular(15) : null,
          border: !compact && !last ? const Border(bottom: BorderSide(color: HostDashboardColors.divider)) : null,
        ),
        child: Row(
          children: [
            ProfileIconTile(
              glyph,
              color: color == HostDashboardColors.ink ? HostDashboardColors.blue : color,
              size: compact ? 30 : 36,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: FText(label, style: ProfileText.value, color: onTap == null ? HostDashboardColors.slate : color),
            ),
            if (value != null) ...[
              const SizedBox(width: 8),
              Expanded(
                child: ProfileValue(value, style: ProfileText.caption, align: TextAlign.end),
              ),
            ],
            const SizedBox(width: 8),
            LucideIcon(
              onTap == null ? LucideGlyph.lock : LucideGlyph.chevronRight,
              color: HostDashboardColors.slate.withValues(alpha: 0.6),
              size: 17,
            ),
          ],
        ),
      ),
    ),
  );
}

class ProfileDetailRow extends StatelessWidget {
  const ProfileDetailRow({
    super.key,
    required this.label,
    required this.glyph,
    this.value,
    this.locked = false,
    this.last = false,
  });
  final String label;
  final LucideGlyph glyph;
  final String? value;
  final bool locked;
  final bool last;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
    decoration: BoxDecoration(
      border: last ? null : const Border(bottom: BorderSide(color: HostDashboardColors.divider)),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ProfileIconTile(glyph, size: 34),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              FText(label, style: ProfileText.caption),
              const SizedBox(height: 3),
              ProfileValue(value),
            ],
          ),
        ),
        if (locked)
          const Padding(
            padding: EdgeInsets.only(top: 10),
            child: LucideIcon(LucideGlyph.lock, color: HostDashboardColors.slate, size: 14),
          ),
      ],
    ),
  );
}
