import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../challenge/domain/challenge_picker.dart';
import 'ringing_view_model.dart';

final challengePickerProvider = Provider<ChallengePicker>((ref) {
  return ChallengePicker();
});

final ringingViewModelProvider =
    NotifierProvider<RingingViewModel, RingingState>(
  RingingViewModel.new,
);
