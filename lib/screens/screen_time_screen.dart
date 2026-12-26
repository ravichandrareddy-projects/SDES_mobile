import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../providers/schedule_provider.dart';
import '../providers/system_permissions_provider.dart';

const _channel = MethodChannel('com.sdes.focus/blocker');

Future<String?> pickScreenTimeApps(BuildContext context, String? initial, {bool saveDefault = false}) async {
  try {
    return await _channel.invokeMethod<String>('chooseApps', {
      'selection': initial,
      'saveDefault': saveDefault,
    });
  } on PlatformException catch (error) {
    if (context.mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(error.message ?? 'Screen Time access is required.')));
    }
    return null;
  }
}

class ScreenTimeScreen extends StatelessWidget {
  const ScreenTimeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final perms = context.watch<SystemPermissionsProvider>();
    final schedule = context.watch<ScheduleProvider>();
    return Scaffold(
      appBar: AppBar(title: const Text('Screen Time')),
      body: SafeArea(
          child: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          const Icon(Icons.shield_outlined, size: 60),
          const SizedBox(height: 24),
          const Text(
              'Choose which apps, categories and websites to pause during focus. Apple keeps your selection private.'),
          const SizedBox(height: 20),
          FilledButton(
            onPressed: () async {
              await pickScreenTimeApps(context, null, saveDefault: true);
              await perms.refresh();
              await schedule.refresh();
            },
            child: Text(perms.blockingReady ? 'Edit focus selection' : 'Allow Screen Time and choose apps'),
          ),
          const SizedBox(height: 20),
          const Text(
              'Use sessions of 15 minutes or longer. Your iPhone shows the Screen Time shield while focus is active.'),
          if (!perms.notification)
            TextButton(onPressed: perms.openNotification, child: const Text('Enable notifications')),
          if (schedule.warning != null) Text(schedule.warning!),
        ],
      )),
    );
  }
}
