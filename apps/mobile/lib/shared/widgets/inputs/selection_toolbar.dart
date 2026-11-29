import 'package:flutter/material.dart';

/// Converts Flutter's screen anchors and follower offset into the root overlay's
/// coordinates. The app viewport can scale and center that overlay on tablets.
Widget buildSelectionToolbar(BuildContext context, EditableTextState editable) {
  final overlay = Overlay.of(editable.context, rootOverlay: true).context.findRenderObject()! as RenderBox;
  final field = editable.context.findRenderObject()! as RenderBox;
  final origin = field.localToGlobal(Offset.zero);
  final anchors = editable.contextMenuAnchors;
  return Transform.translate(
    offset: origin - overlay.globalToLocal(origin),
    child: AdaptiveTextSelectionToolbar.buttonItems(
      anchors: TextSelectionToolbarAnchors(
        primaryAnchor: overlay.globalToLocal(anchors.primaryAnchor),
        secondaryAnchor: anchors.secondaryAnchor == null ? null : overlay.globalToLocal(anchors.secondaryAnchor!),
      ),
      buttonItems: editable.contextMenuButtonItems,
    ),
  );
}
