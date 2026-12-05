import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/app_resume_watcher.dart';
import '../../characters/data/characters_controller.dart';
import '../../session/data/messages_controller.dart';
import '../../session/data/rest_requests_controller.dart';
import '../../sessions/data/sessions_controllers.dart';
import 'campaigns_controller.dart';

class HomeRefresh extends Notifier<void> {
  @override
  void build() {
    final resumes = ref.watch(appResumedAfterBackgroundProvider).listen((_) => request());
    ref.onDispose(resumes.cancel);
  }

  void request() => scheduleMicrotask(() {
    if (ref.mounted) _refresh();
  });

  void _refresh() {
    unawaited(ref.read(campaignsControllerProvider.notifier).reload());
    unawaited(ref.read(myInvitationsControllerProvider.notifier).reload());
    ref.invalidate(mySessionsControllerProvider);
    ref.invalidate(restRequestsControllerProvider);
    ref.invalidate(changeRequestsControllerProvider);
    ref.invalidate(messagesControllerProvider);
    ref.invalidate(campaignCharactersControllerProvider);
  }
}

final homeRefreshProvider = NotifierProvider<HomeRefresh, void>(HomeRefresh.new);
