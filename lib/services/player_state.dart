import 'package:flutter/foundation.dart';
import '../models/deezer_models.dart';

class PlayerStateBus {
  static final ValueNotifier<DeezerTrack?> currentTrack = ValueNotifier<DeezerTrack?>(null);
}
