import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:frndu_mobile/core/network/app_failure.dart';
import 'package:frndu_mobile/core/time.dart';
import 'package:frndu_mobile/features/wallet/offer/data/offer_repository.dart';

/// The Explore offer popup shows at most once per app launch: the first time 13 has loaded, it
/// asks the server for an offer. The state is whether that ask was made (it lives as long as
/// the app process, so switching tabs back to Explore does not show it again).
class OfferPopupController extends Notifier<bool> {
  @override
  bool build() => false;

  /// The offer to show now, or null: already asked this launch, no offer, an expired one, or
  /// the request failed (the popup is optional, so a failure shows nothing).
  Future<WalletOffer?> take() async {
    if (state) return null;
    state = true;
    try {
      final offer = await ref.read(offerRepositoryProvider).current();
      if (offer == null || offer.expired(ref.read(clockProvider)())) return null;
      return offer;
    } on AppFailure {
      return null;
    }
  }
}

final offerPopupProvider = NotifierProvider<OfferPopupController, bool>(OfferPopupController.new);
