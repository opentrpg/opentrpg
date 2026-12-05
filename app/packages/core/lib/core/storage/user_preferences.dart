import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../auth/auth_controller.dart';

String userPreferenceKey(String? userId, String key) => userId == null ? key : 'user.$userId.$key';

final userPreferenceKeyProvider = Provider.family<String, String>(
  (ref, key) => userPreferenceKey(ref.watch(sessionUserIdProvider), key),
);
