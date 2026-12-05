import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;

import '../auth/session_end.dart';

typedef SessionReset = void Function(SignInReturn? signInReturn);

final sessionResetProvider = Provider<SessionReset>((ref) => (_) {});

class SessionScope extends StatefulWidget {
  const SessionScope({super.key, this.overrides = const [], required this.child});

  final List<Override> overrides;
  final Widget child;

  @override
  State<SessionScope> createState() => _SessionScopeState();
}

class _SessionScopeState extends State<SessionScope> {
  var _generation = 0;
  SignInReturn? _signInReturn;

  void _reset(SignInReturn? signInReturn) {
    if (!mounted) return;
    setState(() {
      _generation++;
      _signInReturn = signInReturn;
    });
  }

  @override
  Widget build(BuildContext context) {
    final carried = _signInReturn;
    return ProviderScope(
      key: ValueKey(_generation),
      overrides: [
        ...widget.overrides,
        sessionResetProvider.overrideWithValue(_reset),
        if (carried != null)
          signInReturnProvider.overrideWith(() => SignInReturnController(carried)),
      ],
      child: widget.child,
    );
  }
}
