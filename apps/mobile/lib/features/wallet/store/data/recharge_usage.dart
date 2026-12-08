import 'package:dilki_mobile/core/network/app_failure.dart';
import 'package:dilki_mobile/core/network/json.dart';

/// Purchase equivalents use the package's pricing snapshot, not existing wallet funds.
class RechargeUsageRates {
  const RechargeUsageRates({
    required this.voiceSubunitsPerMinute,
    required this.videoSubunitsPerMinute,
    required this.chatSubunitsPerBlock,
    required this.chatMessagesPerBlock,
  });

  factory RechargeUsageRates.fromJson(Json j) {
    final voice = j.integer('voice_subunits_per_minute');
    final video = j.integer('video_subunits_per_minute');
    final chat = j.integer('chat_subunits_per_block');
    final messages = j.integer('chat_messages_per_block');
    if (voice <= 0 || video <= 0 || chat <= 0 || messages <= 0) {
      throw const ContractFailure('Purchase usage rates must be positive');
    }
    return RechargeUsageRates(
      voiceSubunitsPerMinute: voice,
      videoSubunitsPerMinute: video,
      chatSubunitsPerBlock: chat,
      chatMessagesPerBlock: messages,
    );
  }

  final int voiceSubunitsPerMinute;
  final int videoSubunitsPerMinute;
  final int chatSubunitsPerBlock;
  final int chatMessagesPerBlock;

  int voiceSeconds(int subunits) => subunits * 60 ~/ voiceSubunitsPerMinute;
  int videoSeconds(int subunits) => subunits * 60 ~/ videoSubunitsPerMinute;
  int chatMessages(int subunits) => subunits ~/ chatSubunitsPerBlock * chatMessagesPerBlock;
}
