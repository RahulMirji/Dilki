import 'package:dilki_mobile/core/network/app_failure.dart';
import 'package:dilki_mobile/core/time.dart';
import 'package:dilki_mobile/features/chat/data/chat_session.dart';
import 'package:dilki_mobile/features/wallet/offer/data/offer_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// The Explore offer popup shows at most once per app launch: the first time 13 has loaded, it
/// asks the server for an offer. The state is whether that ask was made (it lives as long as
/// the app process, so switching tabs back to Explore does not show it again).
class OfferPopupController extends Notifier<bool> {
  final _seen = <String?>{};
  final _attempts = <String?, int>{};
  final _pending = <String?>{};
  @override
  bool build() => _seen.contains(ref.watch(chatAccountProvider));

  /// The offer to show now, or null: already asked this launch, no offer, an expired one, or
  /// the request failed (the popup is optional, so a failure shows nothing).
  Future<WalletOffer?> take() async {
    final account = ref.read(chatAccountProvider);
    if (state || _pending.contains(account) || (_attempts[account] ?? 0) >= 2) return null;
    _pending.add(account);
    _attempts[account] = (_attempts[account] ?? 0) + 1;
    try {
      final offer = await ref.read(offerRepositoryProvider).current();
      if (!ref.mounted || ref.read(chatAccountProvider) != account) return null;
      _seen.add(account);
      state = true;
      if (offer == null || offer.expired(ref.read(clockProvider)())) return null;
      return offer;
    } on AppFailure {
      if (ref.mounted && ref.read(chatAccountProvider) == account && _attempts[account]! >= 2) state = true;
      return null;
    } finally {
      _pending.remove(account);
    }
  }
}

final offerPopupProvider = NotifierProvider<OfferPopupController, bool>(OfferPopupController.new);
