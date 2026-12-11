import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'ringing_view_model.dart';

final ringingViewModelProvider =
    NotifierProvider<RingingViewModel, RingingState>(
  RingingViewModel.new,
);
