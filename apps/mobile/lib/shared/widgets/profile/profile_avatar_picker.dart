import 'dart:async';

import 'package:dilki_mobile/core/theme/app_colors.dart';
import 'package:dilki_mobile/core/theme/avatar_palette.dart';
import 'package:dilki_mobile/l10n/app_localizations.dart';
import 'package:dilki_mobile/shared/widgets/avatar/avatar.dart';
import 'package:dilki_mobile/shared/widgets/icons/lucide_icon.dart';
import 'package:flutter/material.dart';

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

  /// The profile has a photo (the server accepted it, or it is kept on this phone): the button
  /// reads "Change photo".
  final bool accepted;
}

/// Three full portraits and two half-visible edge portraits invite horizontal browsing.
class ProfileAvatarPicker extends StatefulWidget {
  const ProfileAvatarPicker({
    super.key,
    required this.avatar,
    required this.onPhoto,
    required this.gender,
    required this.selectedPresetId,
    required this.onPreset,
    this.personalAvatar,
    this.onPersonal,
  });

  final ProfileAvatarUi avatar;
  final VoidCallback? onPhoto;
  final String? gender;
  final String? selectedPresetId;
  final ValueChanged<PresetAvatarTheme>? onPreset;
  final ProfileAvatarUi? personalAvatar;
  final VoidCallback? onPersonal;

  @override
  State<ProfileAvatarPicker> createState() => _ProfileAvatarPickerState();
}

class _ProfileAvatarPickerState extends State<ProfileAvatarPicker> {
  late final _presets = AvatarPalette.presets.where((preset) => preset.gender == widget.gender).toList();
  late int _activePage;
  late int _personalPage;
  late final PageController _pages;

  @override
  void initState() {
    super.initState();
    _activePage = 10000 + _presets.indexWhere((preset) => preset.id == widget.selectedPresetId).clamp(0, 9);
    _personalPage = _activePage;
    _pages = PageController(initialPage: _activePage, viewportFraction: 0.25);
  }

  @override
  void didUpdateWidget(covariant ProfileAvatarPicker oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.selectedPresetId == null) {
      // A newly picked personal photo stays in the centered holder.
      if (widget.personalAvatar != null) {
        if (oldWidget.personalAvatar == null ||
            widget.personalAvatar?.photo != oldWidget.personalAvatar?.photo ||
            widget.personalAvatar?.accepted != oldWidget.personalAvatar?.accepted) {
          _personalPage = _activePage;
        }
      } else if (oldWidget.selectedPresetId != null ||
          widget.avatar.photo != oldWidget.avatar.photo ||
          widget.avatar.uploading != oldWidget.avatar.uploading ||
          widget.avatar.rejected != oldWidget.avatar.rejected) {
        _personalPage = _activePage;
      }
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
    if (widget.personalAvatar != null && _activePage == _personalPage) {
      if (widget.selectedPresetId != null) widget.onPersonal?.call();
      return;
    }
    if (widget.selectedPresetId == null && _activePage == _personalPage) return;
    final preset = _presets[_activePage % _presets.length];
    if (preset.id != widget.selectedPresetId) widget.onPreset?.call(preset);
  }

  Widget _face({required double size, ImageProvider? image, bool personal = false}) {
    final avatar = personal ? widget.personalAvatar ?? widget.avatar : widget.avatar;
    return DilkiAvatar(
      size: size - 6,
      image: personal && avatar.rejected ? null : image,
      initial: personal && !avatar.rejected ? avatar.initial : null,
      busy: personal && avatar.uploading,
    );
  }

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
                        final personal =
                            page == _personalPage &&
                            (widget.personalAvatar != null || (widget.selectedPresetId == null && hasPersonalSurface));
                        void select() {
                          if (centered) {
                            if (personal) {
                              widget.onPersonal?.call();
                            } else {
                              widget.onPreset?.call(preset);
                            }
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
                                    label: personal && widget.personalAvatar != null
                                        ? l.profilePhotoSheetTitle
                                        : '$genderLabel ${page % _presets.length + 1}',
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
                                          image: personal
                                              ? (widget.personalAvatar ?? widget.avatar).photo
                                              : AssetImage(preset.assetPath),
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
