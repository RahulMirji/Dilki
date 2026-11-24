import 'dart:async';

import 'package:dilki_mobile/core/app_providers.dart';
import 'package:dilki_mobile/core/routing/navigation.dart';
import 'package:dilki_mobile/features/payouts/data/payout_method_repository.dart';
import 'package:dilki_mobile/features/payouts/setup/payout_setup_controller.dart';
import 'package:dilki_mobile/features/payouts/setup/payout_setup_view.dart';
import 'package:dilki_mobile/l10n/app_localizations.dart';
import 'package:dilki_mobile/shared/widgets/feedback/dilki_toast.dart';
import 'package:dilki_mobile/shared/widgets/icons/lucide_icon.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// 33 Withdrawal Method Setup. Opened from 32 (rows and "Add payout method") and from 51
/// (`?from=51`, after starting or resubmitting KYC). A saved method goes back with `true`: 32
/// then opens 51, 51 reads its status again. (Replacing this page with 51 would leave 32's
/// `await` on the push open for good: go_router completes a push only when its page pops.)
class PayoutSetupScreen extends ConsumerStatefulWidget {
  const PayoutSetupScreen({super.key, this.params = const {}});

  final Map<String, String> params;

  @override
  ConsumerState<PayoutSetupScreen> createState() => _PayoutSetupScreenState();
}

class _PayoutSetupScreenState extends ConsumerState<PayoutSetupScreen> {
  late final Map<PayoutField, TextEditingController> _text = {
    for (final f in PayoutField.values) f: TextEditingController(),
  };
  late final Map<PayoutField, FocusNode> _focus = {for (final f in PayoutField.values) f: FocusNode()};

  /// Fields the host has left once: their own check shows from then on.
  final _touched = <PayoutField>{};

  PayoutSetupController get _ctrl => ref.read(payoutSetupControllerProvider.notifier);

  @override
  void initState() {
    super.initState();
    for (final MapEntry(key: field, value: node) in _focus.entries) {
      node.addListener(() {
        if (!node.hasFocus && _text[field]!.text.isNotEmpty && _touched.add(field)) setState(() {});
      });
    }
    for (final c in _text.values) {
      c.addListener(_changed);
    }
  }

  void _changed() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    for (final c in _text.values) {
      c.dispose();
    }
    for (final n in _focus.values) {
      n.dispose();
    }
    super.dispose();
  }

  Map<PayoutField, String> get _values => {for (final e in _text.entries) e.key: e.value.text};

  void _toast(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: DilkiToast(message: message, glyph: LucideGlyph.alertCircle),
          backgroundColor: Colors.transparent,
          elevation: 0,
          behavior: SnackBarBehavior.floating,
          padding: EdgeInsets.zero,
        ),
      );
  }

  void _back() {
    if (_ctrl.closeForm()) {
      FocusScope.of(context).unfocus();
      _touched.clear();
      return;
    }
    if (ref.read(payoutSetupControllerProvider).submitting) return;
    context.canPop() ? context.pop() : context.goScreen('32');
  }

  void _continue() {
    if (!_ctrl.openForm()) _toast(AppLocalizations.of(context).payoutSetupUnavailable);
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    final l = AppLocalizations.of(context);
    final result = await _ctrl.submit(_values);
    if (!mounted) return;
    switch (result) {
      case PayoutSaved():
        if (context.canPop()) {
          context.pop(true);
        } else {
          context.goScreen('51');
        }
      case PayoutFieldRejected(:final field):
        _focus[field]!.requestFocus();
      case PayoutCooldownActive():
        _touched.clear();
        _toast(l.payoutSetupCooldownToast);
      case PayoutSaveFailed():
        _toast(l.payoutSetupSaveFailed);
      case PayoutNotSent():
        break;
    }
  }

  bool _fieldError(PayoutSetupState s, PayoutField f) {
    if (s.serverErrors.contains(f)) return true;
    final v = _text[f]!.text;
    return _touched.contains(f) && v.isNotEmpty && !payoutFieldValid(f, v);
  }

  void _edited(PayoutField field) => _ctrl.edited(field);

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(payoutSetupControllerProvider);
    final online = isOnline(ref);
    ref.listen<bool>(onlineProvider.select((v) => v.value ?? true), (was, now) {
      if (was == false && now && ref.read(payoutSetupControllerProvider).load is PayoutSetupFailed) {
        unawaited(_ctrl.load());
      }
    });
    final type = s.selected;
    final body = switch (s.load) {
      PayoutSetupLoading() => PayoutSetupBody.loading,
      PayoutSetupFailed() => PayoutSetupBody.failed,
      PayoutSetupLoaded() => s.form ? PayoutSetupBody.form : PayoutSetupBody.list,
    };
    return PopScope(
      canPop: !s.form && !s.submitting,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _back();
      },
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.dark,
        child: Scaffold(
          resizeToAvoidBottomInset: true,
          body: PayoutSetupView(
            body: body,
            deviceOnline: online,
            selected: type,
            cooldown: s.info?.cooldown,
            fields: {
              if (s.form && type != null)
                for (final f in payoutFieldsOf(type))
                  f: PayoutFieldUi(controller: _text[f]!, focusNode: _focus[f]!, error: _fieldError(s, f)),
            },
            canSubmit: type != null && payoutDraftOf(type, _values) != null,
            submitting: s.submitting,
            onBack: _back,
            onSelect: _ctrl.select,
            onContinue: _continue,
            onSubmit: () => unawaited(_submit()),
            onRetry: () => unawaited(_ctrl.load()),
            onEdited: _edited,
          ),
        ),
      ),
    );
  }
}
