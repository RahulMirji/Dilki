import 'package:dilki_mobile/core/theme/app_colors.dart';
import 'package:flutter/widgets.dart';

/// Only the existing call's media is painted inside Android's system-owned window.
class FloatingCallView extends StatelessWidget {
  const FloatingCallView({super.key, required this.name, this.remoteVideo, this.localVideo, this.photo});
  final String name;
  final Widget? remoteVideo;
  final Widget? localVideo;
  final ImageProvider<Object>? photo;

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: AppColors.navy,
    child: LayoutBuilder(
      builder: (context, bounds) {
        final width = (bounds.maxWidth * .3).clamp(32.0, 100.0);
        return Stack(
          fit: StackFit.expand,
          children: [
            if (remoteVideo != null)
              remoteVideo!
            else
              Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (photo != null)
                      ClipOval(
                        child: Image(image: photo!, width: width * 1.6, height: width * 1.6, fit: BoxFit.cover),
                      ),
                    Padding(
                      padding: const EdgeInsets.all(8),
                      child: Text(
                        name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(color: AppColors.cream, fontSize: 14),
                      ),
                    ),
                  ],
                ),
              ),
            if (localVideo != null)
              Positioned(
                right: 6,
                top: 6,
                width: width,
                height: width * 4 / 3,
                child: ClipRRect(borderRadius: BorderRadius.circular(8), child: localVideo!),
              ),
          ],
        );
      },
    ),
  );
}
