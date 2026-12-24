// OWNER: UI agent. Game review popup: stars, an optional note, then thanks.
import 'package:material_ui/material_ui.dart';

import '../../contracts/app_keys.dart';
import '../../contracts/ui_feedback.dart';
import '../l10n.dart';
import '../theme/tokens.dart';
import '../widgets/art.dart';
import '../widgets/common.dart';

class ReviewPopup extends StatefulWidget {
  const ReviewPopup({
    super.key,
    required this.onSubmit,
    required this.onNotNow,
    required this.onDone,
    this.maxCommentLength = 500,
    this.initialRating = 0,
    this.initialSent = false,
  });

  /// Rating 1–5 and the note (may be empty). The popup then shows its thanks.
  final void Function(int rating, String comment) onSubmit;

  /// Closed without a review.
  final VoidCallback onNotNow;

  /// Closed after the thanks.
  final VoidCallback onDone;
  final int maxCommentLength;

  /// Starting stars and thanks card (screenshots and tests).
  final int initialRating;
  final bool initialSent;

  @override
  State<ReviewPopup> createState() => _ReviewPopupState();
}

class _ReviewPopupState extends State<ReviewPopup> {
  final _comment = TextEditingController();
  late int _rating = widget.initialRating;
  late bool _sent = widget.initialSent;

  @override
  void dispose() {
    _comment.dispose();
    super.dispose();
  }

  void _pick(int n) {
    UiFeedback.of(context).sound(UiSound.starPop);
    setState(() => _rating = n);
  }

  void _send() {
    if (_rating == 0) return;
    FocusScope.of(context).unfocus();
    widget.onSubmit(_rating, _comment.text);
    setState(() => _sent = true);
  }

  String _ratingWord(BuildContext context) => switch (_rating) {
    1 => context.l10n.reviewRating1,
    2 => context.l10n.reviewRating2,
    3 => context.l10n.reviewRating3,
    4 => context.l10n.reviewRating4,
    5 => context.l10n.reviewRating5,
    _ => context.l10n.reviewTapStar,
  };

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return PopupScrim(
      child: PopupCard(
        key: AppKeys.reviewPopup,
        badge: l.reviewBadge,
        hero: PipOnStone(_sent ? PipPose.hero : PipPose.happy, width: 170, sparkles: _sent),
        children: _sent ? _thanks(context) : _form(context),
      ),
    );
  }

  List<Widget> _form(BuildContext context) {
    final l = context.l10n;
    return [
      const SizedBox(height: 10),
      Text(
        l.reviewTitle,
        textAlign: TextAlign.center,
        style: AppText.serif(24, color: AppColors.textPrimary),
      ),
      const SizedBox(height: 6),
      Text(
        l.reviewBody,
        textAlign: TextAlign.center,
        style: AppText.ui(14, weight: 700, color: AppColors.muted),
      ),
      const SizedBox(height: 14),
      Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          for (var n = 1; n <= 5; n++)
            Semantics(
              selected: n <= _rating,
              child: Pressable(
                key: AppKeys.reviewStar(n),
                sound: false,
                semanticLabel: l.reviewStarLabel(n),
                onTap: () => _pick(n),
                child: Padding(
                  padding: const EdgeInsets.all(3),
                  child: AnimatedScale(
                    duration: AppMotion.fast,
                    scale: n == _rating ? 1.15 : 1,
                    child: ArtIcon(n <= _rating ? Art.star : Art.starEmpty, size: 42),
                  ),
                ),
              ),
            ),
        ],
      ),
      const SizedBox(height: 4),
      Text(
        _ratingWord(context),
        style: AppText.ui(15, weight: 800, color: _rating == 0 ? AppColors.muted : AppColors.ink),
      ),
      const SizedBox(height: 12),
      TextField(
        key: AppKeys.reviewComment,
        controller: _comment,
        minLines: 2,
        maxLines: 4,
        maxLength: widget.maxCommentLength,
        textCapitalization: TextCapitalization.sentences,
        style: AppText.ui(15, weight: 600),
        decoration: InputDecoration(
          hintText: l.reviewCommentHint,
          hintStyle: AppText.ui(15, color: AppColors.inkMuted),
          filled: true,
          fillColor: AppColors.wellSoft,
          contentPadding: const EdgeInsets.all(12),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(11), borderSide: BorderSide.none),
        ),
      ),
      const SizedBox(height: 10),
      GameButton(key: AppKeys.reviewSubmit, label: l.reviewSubmit, onTap: _rating == 0 ? null : _send),
      const SizedBox(height: 6),
      TextButton(
        key: AppKeys.reviewNotNow,
        onPressed: widget.onNotNow,
        child: Text(l.reviewNotNow, style: AppText.ui(14, color: AppColors.muted, weight: 800)),
      ),
    ];
  }

  List<Widget> _thanks(BuildContext context) {
    final l = context.l10n;
    return [
      const SizedBox(height: 10),
      Text(
        l.reviewThanksTitle,
        textAlign: TextAlign.center,
        style: AppText.serif(26, color: AppColors.textPrimary),
      ),
      const SizedBox(height: 8),
      Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [for (var n = 1; n <= 5; n++) ArtIcon(n <= _rating ? Art.star : Art.starEmpty, size: 26)],
      ),
      const SizedBox(height: 8),
      Text(
        l.reviewThanksBody,
        textAlign: TextAlign.center,
        style: AppText.ui(14, weight: 700, color: AppColors.muted),
      ),
      const SizedBox(height: 18),
      GameButton(key: AppKeys.reviewDone, label: l.continueLabel, onTap: widget.onDone),
    ];
  }
}
