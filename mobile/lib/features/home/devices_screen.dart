/// F06 device registry screen (compile-safe stub for F07 gates). The full
/// registry UI arrives with the F06 task; this stub keeps the route
/// compiling and explains that no device is registered yet.
library;

import 'package:flutter/material.dart';

import 'package:test_p1/design_system/components/app_scaffold.dart';
import 'package:test_p1/design_system/components/empty_state.dart';
import 'package:test_p1/l10n/l10n.dart';

/// The device registry screen.
class DevicesScreen extends StatelessWidget {
  const DevicesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return AppScaffold(
      title: context.l10n.syncDevice,
      body: EmptyState(
        icon: Icons.devices_outlined,
        title: context.l10n.syncDevice,
        message: context.l10n.syncNoDevice,
      ),
    );
  }
}
