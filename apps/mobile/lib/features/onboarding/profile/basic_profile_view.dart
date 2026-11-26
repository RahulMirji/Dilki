import 'dart:async';

import 'package:dilki_mobile/core/theme/app_colors.dart';
import 'package:dilki_mobile/core/theme/app_text.dart';
import 'package:dilki_mobile/core/theme/avatar_palette.dart';
import 'package:dilki_mobile/features/auth/phone/phone_view.dart' show ButtonUi;
import 'package:dilki_mobile/features/onboarding/profile/data/profile_models.dart';
import 'package:dilki_mobile/features/onboarding/profile/profile_form_controls.dart';
import 'package:dilki_mobile/features/onboarding/profile/profile_form_layout.dart';
import 'package:dilki_mobile/l10n/app_localizations.dart';
import 'package:dilki_mobile/shared/widgets/avatar/avatar.dart';
import 'package:dilki_mobile/shared/widgets/feedback/inline_message.dart';
import 'package:dilki_mobile/shared/widgets/icons/lucide_icon.dart';
import 'package:dilki_mobile/shared/widgets/navigation/top_bar.dart';
import 'package:dilki_mobile/shared/widgets/selection/chips.dart';
import 'package:dilki_mobile/shared/widgets/text/ftext.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Feedback between navigation and the page introduction.
enum ProfileBanner { error, offline }

/// What the avatar block shows.
class ProfileAvatarUi {
  const ProfileAvatarUi({
    this.photo,
    this.initial,
    this.uploading = false,
    this.rejected = false,
    this.accepted = false,
  });

  /// The local preview of the cropped photo.
  final ImageProvider? photo;

  /// The nickname's first letter (the fallback avatar), when there is one.
  final String? initial;
  final bool uploading;

  /// Moderation refused the photo: the default avatar and the message.
  final bool rejected;

  /// The profile has a photo (the server accepted it, or it is kept on this phone): the link
  /// reads "Change photo".
  final bool accepted;
}

/// 06 Basic Profile, drawn from its inputs (see `BasicProfileScreen` for the wiring). Values that
/// come from the server are null while the options load; their elements are left out then.
class BasicProfileView extends StatelessWidget {
  const BasicProfileView({
    super.key,
    required this.host,
    required this.avatar,
    required this.nicknameController,
    required this.nicknameFocus,
    required this.nicknameKey,
    required this.referralController,
    required this.referralFocus,
    required this.referralKey,
    required this.scrollController,
    required this.button,
    required this.onBack,
    required this.onSave,
    required this.onNicknameChanged,
    required this.onDateOfBirth,
    required this.onState,
    this.onLanguage,
    required this.onReferralToggle,
    required this.onReferralChanged,
    this.onPhoto,
    this.avatarGender,
    this.selectedAvatarPresetId,
    this.onAvatarPreset,
    this.banner,
    this.actionLabel,
    this.nicknameEnabled = true,
    this.nicknameCount = 0,
    this.nicknameMax,
    this.nicknameFormatters = const [],
    this.nicknameError,
    this.dateOfBirth,
    this.age,
    this.minAge,
    this.datePickerOpen = false,
    this.stateName,
    this.statePickerOpen = false,
    this.languages,
    this.selectedLanguages = const [],
    this.languagesMin,
    this.languagesMax,
    this.referralAvailable = false,
    this.referralOpen = false,
    this.referralFormatters = const [],
    this.referralInvalid = false,
  });

  /// The host variant (Host-* frames): "callers" in the subtitle, Continue instead of Complete Setup.
  final bool host;
  final ProfileBanner? banner;
  final String? actionLabel;
  final bool nicknameEnabled;
  final ProfileAvatarUi avatar;

  /// Takes a photo (opens the camera); null disables the edit control (no photo limits from the
  /// server).
  final VoidCallback? onPhoto;
  final String? avatarGender;
  final String? selectedAvatarPresetId;
  final ValueChanged<PresetAvatarTheme>? onAvatarPreset;

  final TextEditingController nicknameController;
  final FocusNode nicknameFocus;
  final GlobalKey nicknameKey;

  /// Characters typed (the counter); [nicknameMax] is the server's limit.
  final int nicknameCount;
  final int? nicknameMax;
  final List<TextInputFormatter> nicknameFormatters;

  /// The message under the nickname when the server refused it.
  final String? nicknameError;

  /// The chosen date, formatted for the field.
  final String? dateOfBirth;
  final int? age;
  final int? minAge;
  final bool datePickerOpen;
  final String? stateName;
  final bool statePickerOpen;
  final List<ProfileChoice>? languages;
  final List<String> selectedLanguages;
  final int? languagesMin;
  final int? languagesMax;

  /// The server sent referral rules (the row shows).
  final bool referralAvailable;
  final bool referralOpen;
  final TextEditingController referralController;
  final FocusNode referralFocus;
  final GlobalKey referralKey;
  final List<TextInputFormatter> referralFormatters;
  final bool referralInvalid;

  final ScrollController scrollController;
  final ButtonUi button;
  final VoidCallback onBack;
  final VoidCallback onSave;
  final ValueChanged<String> onNicknameChanged;
  final VoidCallback onDateOfBirth;
  final VoidCallback onState;
  final ValueChanged<String>? onLanguage;
  final VoidCallback onReferralToggle;
  final ValueChanged<String> onReferralChanged;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);

    return ProfileFormLayout(
      scrollController: scrollController,
      topBar: DilkiTopBar(
        leading: TopBarButton(glyph: LucideGlyph.arrowLeft, onTap: onBack, semanticLabel: l.back),
        center: StepProgress(step: 5, total: 7, semanticLabel: l.stepOf(5, 7)),
      ),
      action: ProfileSubmitButton(
        label: actionLabel ?? (host ? l.profileContinue : l.profileCompleteSetup),
        onPressed: button == ButtonUi.disabled ? null : onSave,
        loading: button == ButtonUi.loading,
      ),
      banner: banner == null
          ? null
          : ProfileStatusBanner(
              message: banner == ProfileBanner.offline ? l.offlineBanner : l.genericError,
              offline: banner == ProfileBanner.offline,
            ),
      children: [
        Semantics(
          header: true,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Flexible(child: FText(l.profileTitle, style: AppText.h1)),
              const SizedBox(width: 8),
              const CustomPaint(size: Size(24, 24), painter: _IntroAccentPainter()),
            ],
          ),
        ),
        const SizedBox(height: 8),
        FText(host ? l.profileSubtitleHost : l.profileSubtitle, style: AppText.bodyLarge),
        const SizedBox(height: 12),
        ProfileFullWidth(
          child: _AvatarBlock(
            key: ValueKey(avatarGender),
            avatar: avatar,
            onPhoto: onPhoto,
            gender: avatarGender,
            selectedPresetId: selectedAvatarPresetId,
            onPreset: onAvatarPreset,
          ),
        ),
        if (avatar.rejected) ...[const SizedBox(height: 8), InlineMessage(message: l.profilePhotoRejected)],
        const SizedBox(height: 16),
        ListenableBuilder(
          listenable: nicknameFocus,
          builder: (context, _) => _FieldLabel(
            label: l.profileNicknameLabel,
            glyph: LucideGlyph.user,
            counter: nicknameMax == null || (nicknameCount == 0 && !nicknameFocus.hasFocus)
                ? null
                : l.profileNicknameCount(nicknameCount, nicknameMax!),
            counterColor: nicknameMax != null && nicknameCount >= nicknameMax! ? AppColors.error : AppColors.slate,
          ),
        ),
        const SizedBox(height: 4),
        KeyedSubtree(
          key: nicknameKey,
          child: ProfileTextInput(
            enabled: nicknameEnabled,
            controller: nicknameController,
            focusNode: nicknameFocus,
            hint: l.profileNicknameHint,
            label: l.profileNicknameLabel,
            error: nicknameError != null,
            onChanged: onNicknameChanged,
            inputFormatters: nicknameFormatters,
            textCapitalization: TextCapitalization.words,
            autofillHints: const [AutofillHints.nickname],
          ),
        ),
        if (nicknameError != null) ...[
          const SizedBox(height: 8),
          InlineMessage(message: nicknameError!),
        ],
        const SizedBox(height: 16),
        _FieldLabel(label: l.profileDobLabel, glyph: LucideGlyph.calendar),
        const SizedBox(height: 4),
        ProfilePickerField(
          value: dateOfBirth,
          hint: l.profileDobHint,
          glyph: LucideGlyph.calendar,
          label: l.profileDobLabel,
          focused: datePickerOpen,
          onTap: minAge == null ? null : onDateOfBirth,
          accessory: age == null ? null : _AgePill(label: l.profileAge(age!)),
        ),
        if (minAge != null && dateOfBirth != null) ...[
          const SizedBox(height: 8),
          _Helper(text: l.profileDobHelper(minAge!)),
        ],
        const SizedBox(height: 16),
        _FieldLabel(label: l.profileStateLabel, glyph: LucideGlyph.mapPin),
        const SizedBox(height: 4),
        ProfilePickerField(
          value: stateName,
          hint: l.profileStateHint,
          glyph: LucideGlyph.chevronDown,
          label: l.profileStateLabel,
          focused: statePickerOpen,
          onTap: minAge == null ? null : onState,
        ),
        if (languages != null && languagesMin != null && languagesMax != null) ...[
          const SizedBox(height: 16),
          _FieldLabel(
            label: l.profileLanguagesLabel,
            glyph: LucideGlyph.globe,
            counter: l.profileLanguagesCount(selectedLanguages.length, languagesMax!),
          ),
          const SizedBox(height: 12),
          DilkiChipWrap(
            children: [
              for (final language in languages!)
                DilkiChip(
                  label: language.name,
                  state: selectedLanguages.contains(language.code)
                      ? DilkiChipState.selected
                      : onLanguage == null || selectedLanguages.length >= languagesMax!
                      ? DilkiChipState.disabled
                      : DilkiChipState.unselected,
                  onTap: () => onLanguage?.call(language.code),
                ),
            ],
          ),
        ],
        if (referralAvailable) ...[
          const SizedBox(height: 16),
          _ReferralToggle(label: l.profileReferralToggle, open: referralOpen, onTap: onReferralToggle),
          if (referralOpen) ...[
            const SizedBox(height: 8),
            KeyedSubtree(
              key: referralKey,
              child: ProfileTextInput(
                controller: referralController,
                focusNode: referralFocus,
                hint: l.profileReferralHint,
                label: l.profileReferralToggle,
                error: referralInvalid,
                onChanged: onReferralChanged,
                inputFormatters: referralFormatters,
                textCapitalization: TextCapitalization.characters,
              ),
            ),
            const SizedBox(height: 8),
            if (referralInvalid) InlineMessage(message: l.profileReferralInvalid),
          ],
        ],
      ],
    );
  }
}

/// Three full portraits and two half-visible edge portraits invite horizontal browsing.
class _AvatarBlock extends StatefulWidget {
  const _AvatarBlock({
    super.key,
    required this.avatar,
    required this.onPhoto,
    required this.gender,
    required this.selectedPresetId,
    required this.onPreset,
  });

  final ProfileAvatarUi avatar;
  final VoidCallback? onPhoto;
  final String? gender;
  final String? selectedPresetId;
  final ValueChanged<PresetAvatarTheme>? onPreset;

  @override
  State<_AvatarBlock> createState() => _AvatarBlockState();
}

class _AvatarBlockState extends State<_AvatarBlock> {
  late final _presets = AvatarPalette.presets.where((preset) => preset.gender == widget.gender).toList();
  late int _activePage = 10000 + _presets.indexWhere((preset) => preset.id == widget.selectedPresetId).clamp(0, 9);
  late int _personalPage = _activePage;
  late final _pages = PageController(initialPage: _activePage, viewportFraction: 0.25);

  @override
  void didUpdateWidget(covariant _AvatarBlock oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.selectedPresetId == null) {
      // A newly picked personal photo stays in the centered holder.
      _personalPage = _activePage;
    } else if (widget.selectedPresetId != oldWidget.selectedPresetId && _presets.isNotEmpty) {
      final index = _presets.indexWhere((preset) => preset.id == widget.selectedPresetId);
      if (index >= 0 && _activePage % _presets.length != index) {
        _activePage += index - _activePage % _presets.length;
        if (_pages.hasClients) _pages.jumpToPage(_activePage);
      }
    }
  }

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  void _commitSettledPage() {
    if (widget.onPreset == null || _presets.isEmpty) return;
    if (widget.selectedPresetId == null && _activePage == _personalPage) return;
    final preset = _presets[_activePage % _presets.length];
    if (preset.id != widget.selectedPresetId) widget.onPreset?.call(preset);
  }

  Widget _face({required double size, ImageProvider? image, bool personal = false}) => DilkiAvatar(
    size: size - 6,
    image: personal && widget.avatar.rejected ? null : image,
    initial: personal && !widget.avatar.rejected ? widget.avatar.initial : null,
    busy: personal && widget.avatar.uploading,
  );

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final label = widget.avatar.accepted ? l.profileChangePhoto : l.profileAddPhoto;
    final genderLabel = widget.gender == 'MALE' ? l.genderMale : l.genderFemale;
    return LayoutBuilder(
      builder: (context, constraints) {
        // The outer portrait centers sit on the viewport edges, exposing exactly half each.
        const mediumScale = 0.68;
        const smallScale = 0.46;
        const gap = 12.0;
        final size = (constraints.maxWidth - 4 * gap) / (1 + 2 * mediumScale + smallScale);
        final mediumSize = size * mediumScale;
        final smallSize = size * smallScale;
        final nearOffset = (size + mediumSize) / 2 + gap;
        final farOffset = constraints.maxWidth / 2;
        final pages = _pages;
        return SizedBox(
          height: size + 8,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              if (_presets.isEmpty)
                Center(
                  child: Container(
                    key: const ValueKey('profile-avatar-holder'),
                    width: size,
                    height: size,
                    padding: const EdgeInsets.all(3),
                    decoration: const BoxDecoration(color: AppColors.white, shape: BoxShape.circle),
                    child: _face(size: size, image: widget.avatar.photo, personal: true),
                  ),
                )
              else
                NotificationListener<ScrollEndNotification>(
                  onNotification: (notification) {
                    if (notification.depth == 0) _commitSettledPage();
                    return false;
                  },
                  child: PageView.builder(
                    key: const ValueKey('profile-avatar-presets'),
                    controller: pages,
                    physics: widget.onPreset == null ? const NeverScrollableScrollPhysics() : const PageScrollPhysics(),
                    onPageChanged: (page) {
                      setState(() => _activePage = page);
                    },
                    itemBuilder: (context, page) => AnimatedBuilder(
                    animation: pages,
                    builder: (context, _) {
                      final relativePage = page - (pages.hasClients ? pages.page ?? _activePage : _activePage);
                      final distance = relativePage.abs();
                      // Only the center and two neighbors on each side paint or expose accessibility actions.
                      if ((page - _activePage).abs() > 2) return const SizedBox.shrink();
                      // Interpolate positions and diameters together so every visible edge gap stays equal during a drag.
                      final position = distance <= 1
                          ? nearOffset * distance
                          : distance <= 2
                          ? nearOffset + (farOffset - nearOffset) * (distance - 1)
                          : farOffset + (smallSize + gap) * (distance - 2);
                      final translation =
                          (position - distance * constraints.maxWidth * pages.viewportFraction) * relativePage.sign;
                      final scale = distance <= 1
                          ? 1 + (mediumScale - 1) * distance
                          : distance <= 2
                          ? mediumScale + (smallScale - mediumScale) * (distance - 1)
                          : smallScale;
                      final emphasis = (1.0 - distance).clamp(0.0, 1.0).toDouble();
                      final edgeFade = ((2.5 - distance) * 2).clamp(0.0, 1.0).toDouble();
                      final preset = _presets[page % _presets.length];
                      final centered = page == _activePage;
                      final hasPersonalSurface =
                          widget.avatar.photo != null || widget.avatar.uploading || widget.avatar.rejected;
                      final personal = widget.selectedPresetId == null && hasPersonalSurface && page == _personalPage;
                      void select() {
                        if (centered) {
                          if (!personal) widget.onPreset?.call(preset);
                        } else {
                          unawaited(
                            pages.animateToPage(
                              page,
                              duration: const Duration(milliseconds: 300),
                              curve: Curves.easeInOutCubic,
                            ),
                          );
                        }
                      }

                      return Center(
                        child: OverflowBox(
                          minWidth: size,
                          maxWidth: size,
                          minHeight: size,
                          maxHeight: size,
                          child: Transform.translate(
                            offset: Offset(translation, 0),
                            child: Transform.scale(
                              scale: scale,
                              child: Opacity(
                                opacity:
                                    (distance <= 1
                                        ? 0.66 + 0.34 * emphasis
                                        : 0.66 - 0.28 * (distance - 1).clamp(0.0, 1.0)) *
                                    edgeFade,
                                child: Semantics(
                                  label: '$genderLabel ${page % _presets.length + 1}',
                                  button: true,
                                  selected: centered,
                                  enabled: widget.onPreset != null,
                                  onTap: widget.onPreset == null ? null : select,
                                  excludeSemantics: true,
                                  child: GestureDetector(
                                    onTap: widget.onPreset == null ? null : select,
                                    child: Container(
                                      key: centered
                                          ? const ValueKey('profile-avatar-holder')
                                          : ValueKey('profile-avatar-neighbor-$page'),
                                      width: size,
                                      height: size,
                                      padding: const EdgeInsets.all(3),
                                      decoration: BoxDecoration(
                                        color: Color.lerp(AppColors.white, AppColors.blue, emphasis),
                                        shape: BoxShape.circle,
                                      ),
                                      child: _face(
                                        size: size,
                                        image: personal ? widget.avatar.photo : AssetImage(preset.assetPath),
                                        personal: personal,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
              Positioned.fill(
                child: Center(
                  child: SizedBox.square(
                    dimension: size,
                    child: Stack(
                      clipBehavior: Clip.none,
                      children: [
                        Positioned(
                          right: -4,
                          bottom: -4,
                          child: Semantics(
                            button: widget.onPhoto != null,
                            enabled: widget.onPhoto != null,
                            label: label,
                            value: widget.avatar.uploading ? l.profilePhotoUploading : null,
                            onTap: widget.onPhoto,
                            excludeSemantics: true,
                            child: Material(
                              color: Colors.transparent,
                              child: InkWell(
                                onTap: widget.onPhoto,
                                customBorder: const CircleBorder(),
                                child: SizedBox.square(
                                  dimension: 48,
                                  child: Center(
                                    child: Container(
                                      width: 32,
                                      height: 32,
                                      decoration: BoxDecoration(
                                        color: widget.onPhoto == null
                                            ? AppColors.blue.withValues(alpha: 0.5)
                                            : AppColors.blue,
                                        shape: BoxShape.circle,
                                        border: Border.all(color: AppColors.white, width: 3),
                                      ),
                                      child: const Center(
                                        child: LucideIcon(LucideGlyph.pencil, size: 20, color: AppColors.white),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _IntroAccentPainter extends CustomPainter {
  const _IntroAccentPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = AppColors.blue
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(const Offset(3, 9), const Offset(5, 1), paint);
    canvas.drawLine(const Offset(10, 14), const Offset(18, 6), paint);
    canvas.drawLine(const Offset(16, 22), const Offset(24, 21), paint);
  }

  @override
  bool shouldRepaint(_IntroAccentPainter oldDelegate) => false;
}

/// Natural-height labels and counters wrap with large type instead of using fixed baselines.
class _FieldLabel extends StatelessWidget {
  const _FieldLabel({required this.label, required this.glyph, this.counter, this.counterColor = AppColors.slate});

  final String label;
  final LucideGlyph glyph;
  final String? counter;
  final Color counterColor;

  @override
  Widget build(BuildContext context) => ConstrainedBox(
    constraints: const BoxConstraints(minHeight: 24),
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          LucideIcon(glyph, size: 20, color: AppColors.navy),
          const SizedBox(width: 8),
          Expanded(
            child: FText(label, style: AppText.button, color: AppColors.navy),
          ),
          if (counter != null) ...[
            const SizedBox(width: 8),
            FText(counter!, style: AppText.caption, color: counterColor),
          ],
        ],
      ),
    ),
  );
}

/// Reserve one helper line while the server's age limits load.
class _Helper extends StatelessWidget {
  const _Helper({required this.text});

  final String? text;

  @override
  Widget build(BuildContext context) => text == null ? const SizedBox.shrink() : FText(text!, style: AppText.notice);
}

/// Age remains a separate accessory, never overlaid on the selected date.
class _AgePill extends StatelessWidget {
  const _AgePill({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
    decoration: BoxDecoration(color: AppColors.blueTint, borderRadius: BorderRadius.circular(8)),
    child: FText(label, style: AppText.caption, color: AppColors.blue),
  );
}

/// Optional referral disclosure keeps a full touch target and wraps translated labels.
class _ReferralToggle extends StatelessWidget {
  const _ReferralToggle({required this.label, required this.open, required this.onTap});

  final String label;
  final bool open;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    expanded: open,
    child: TextButton(
      onPressed: onTap,
      style: TextButton.styleFrom(
        foregroundColor: AppColors.blue,
        padding: EdgeInsets.zero,
        minimumSize: const Size(0, 48),
        alignment: AlignmentDirectional.centerStart,
      ),
      child: Row(
        children: [
          Flexible(
            child: FText(label, style: AppText.label, color: AppColors.blue),
          ),
          const SizedBox(width: 8),
          LucideIcon(open ? LucideGlyph.chevronUp : LucideGlyph.chevronDown, size: 20, color: AppColors.blue),
        ],
      ),
    ),
  );
}
