import 'package:cricket_engine/cricket_engine.dart';
import 'package:flutter/material.dart';

import '../../data/providers.dart';
import 'ball_edit.dart';
import 'scoring_logic.dart';
import 'widgets/score_panels.dart';
import 'widgets/sheets.dart';

/// Opens a recorded ball for correction and replays the match with it.
/// Works for any ball of the match, however long ago.
Future<void> correctBall(
  BuildContext context,
  MatchController controller,
  Match match,
  DeliveryRecord ball,
) async {
  final edit = await showScoringSheet<BallEdit>(
    context,
    EditBallSheet(
      ball: ball,
      label: ballInWords(ball.delivery, match.setup.rules).toLowerCase(),
      title: ballPosition(match, ball),
      nameOf: nameLookup(match.setup),
    ),
  );
  if (edit == null || !context.mounted) return;
  final fixed = correctedLog(match, ball, edit);
  String message;
  try {
    await controller.replaceEvents(fixed.events);
    message = fixed.note ?? 'Ball corrected';
  } on IllegalEventException catch (e) {
    message = 'That change does not fit what happened later: ${e.message}';
  }
  if (context.mounted) showMessage(context, message);
}

void showMessage(BuildContext context, String message) =>
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
