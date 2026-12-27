import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../providers/ego_inventory.dart';
import '../providers/schedule_provider.dart';
import '../theme/sdes_theme.dart';

const auroraGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xff163f48), Color(0xff25305a), Color(0xff542a70)]);

class CoinButton extends StatelessWidget {
  const CoinButton({super.key});
  @override
  Widget build(BuildContext context) {
    final balance = context.watch<ScheduleProvider>().coins;
    return TextButton.icon(
      style: TextButton.styleFrom(
          backgroundColor: const Color(0xffffefc6),
          foregroundColor: SDESColors.ink,
          minimumSize: const Size(0, 40)),
      onPressed: () => CoinShop.open(context),
      icon: const Icon(Icons.toll_rounded, size: 19, color: Color(0xffa45500)),
      label: Text('$balance',
          semanticsLabel: '$balance Ego Coins, open shop', style: SDESFonts.display(size: 15)),
    );
  }
}

class CoinShop extends StatefulWidget {
  const CoinShop({super.key});
  static void open(BuildContext context) {
    Navigator.push(context, MaterialPageRoute(builder: (_) => const CoinShop()));
  }

  @override
  State<CoinShop> createState() => _CoinShopState();
}

class _CoinShopState extends State<CoinShop> {
  late final Timer clock;
  bool saving = false;

  @override
  void initState() {
    super.initState();
    clock = Timer.periodic(const Duration(minutes: 1), (_) => setState(() {}));
  }

  @override
  void dispose() {
    clock.cancel();
    super.dispose();
  }

  void message(String value) {
    if (mounted)
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(value)));
  }

  Future<void> change(EgoItem item) async {
    final schedule = context.read<ScheduleProvider>();
    final inventory = schedule.inventory;
    final owned = inventory.owns(item);
    final enable = !inventory.equipped(item);
    if (!owned) {
      final confirm = await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
                title: Text('Unlock ${item.title}?'),
                content: Text(
                    'Spend ${item.cost} Ego Coins to keep this item. You’ll have ${schedule.coins - item.cost} left.'),
                actions: [
                  TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
                  FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Unlock')),
                ],
              ));
      if (!mounted || confirm != true) return;
    }
    setState(() => saving = true);
    try {
      final success = await schedule.equip(item, enable);
      if (!success) {
        message('Could not save the change. Check your balance.');
        return;
      }
      message('${item.title} ${!owned ? "unlocked and equipped" : enable ? "equipped" : "removed"}.');
    } catch (_) {
      message('Could not save this item. Try again.');
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final schedule = context.watch<ScheduleProvider>();
    final now = DateTime.now();
    final today = schedule.progressOn(now);
    final balance = schedule.coins;
    final history = schedule.history.earnings(now);
    final dates = history.keys.toList()..sort((a, b) => b.compareTo(a));
    final android = defaultTargetPlatform == TargetPlatform.android;
    Widget itemCard(EgoItem item) {
      final active = schedule.inventory.equipped(item);
      final owned = schedule.inventory.owns(item);
      final missing = item.cost - balance;
      final canUse = owned || missing <= 0;
      final icon = switch (item) {
        EgoItem.sparks => Icons.auto_awesome,
        EgoItem.crown => Icons.workspace_premium_rounded,
        EgoItem.aurora => Icons.gradient_rounded,
        EgoItem.rift => Icons.bolt_rounded,
      };
      return Container(
          padding: const EdgeInsets.all(16),
          margin: const EdgeInsets.only(bottom: 12),
          decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: active ? SDESColors.violetLight : SDESColors.cardBorder)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Row(children: [
              Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                      gradient: item == EgoItem.aurora ? auroraGradient : SDESColors.cosmicGradient,
                      borderRadius: BorderRadius.circular(14)),
                  child: Icon(icon,
                      color: item == EgoItem.rift ? const Color(0xffd1acff) : const Color(0xffffd574))),
              const SizedBox(width: 12),
              Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(item.title, style: SDESFonts.display(size: 17)),
                Text(
                    active
                        ? 'Equipped'
                        : owned
                            ? 'Owned'
                            : '${item.cost} coins',
                    style: SDESFonts.body(
                        size: 13,
                        color: active ? SDESColors.cyanLight : SDESColors.violet,
                        weight: FontWeight.w700)),
              ])),
            ]),
            const SizedBox(height: 10),
            Text(item.description, style: SDESFonts.body(size: 14, color: SDESColors.textSecondary)),
            const SizedBox(height: 10),
            Wrap(alignment: WrapAlignment.end, spacing: 8, children: [
              if (item.androidOnly)
                TextButton(
                    onPressed: () async {
                      try {
                        await schedule.inventory.preview(item);
                      } catch (_) {
                        message('Preview unavailable.');
                      }
                    },
                    child: const Text('Preview')),
              FilledButton.tonal(
                onPressed: saving || !canUse ? null : () => change(item),
                child: Text(active
                    ? 'Remove'
                    : owned
                        ? 'Equip'
                        : canUse
                            ? 'Unlock'
                            : 'Need $missing more'),
              ),
            ]),
          ]));
    }

    return Scaffold(
        backgroundColor: SDESColors.bg,
        appBar: AppBar(title: const Text('Ego Coins')),
        body: SafeArea(
            child: ListView(padding: const EdgeInsets.fromLTRB(20, 12, 20, 32), children: [
          Container(
              padding: const EdgeInsets.all(22),
              decoration: BoxDecoration(gradient: auroraGradient, borderRadius: BorderRadius.circular(26)),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Available balance', style: SDESFonts.body(size: 14, color: Colors.white70)),
                Row(children: [
                  const Icon(Icons.toll_rounded, size: 36, color: Color(0xffffd574)),
                  const SizedBox(width: 10),
                  Expanded(child: Text('$balance', style: SDESFonts.display(size: 42, color: Colors.white)))
                ]),
                const Divider(color: Colors.white24, height: 24),
                Text('Today’s estimate  +${today.coins}',
                    style: SDESFonts.display(size: 17, color: const Color(0xff79efcd))),
                const SizedBox(height: 5),
                Text(
                    '94–100% earns 3 coins. 50–93% earns 2. Coins arrive after midnight. Rest days keep your streak.',
                    style: SDESFonts.body(size: 13, height: 1.45, color: Colors.white)),
              ])),
          const SizedBox(height: 20),
          Text('Ego shop', style: SDESFonts.display(size: 20)),
          const SizedBox(height: 6),
          Text('Unlock once on this device. Equip or remove for free.',
              style: SDESFonts.body(size: 13, color: SDESColors.textSecondary)),
          const SizedBox(height: 14),
          for (final item in EgoItem.values)
            if (android || !item.androidOnly) itemCard(item),
          const SizedBox(height: 10),
          Text('Recent earnings', style: SDESFonts.display(size: 19)),
          if (dates.isEmpty)
            const Padding(
                padding: EdgeInsets.only(top: 10),
                child: Text('Reach 50% of your daily plan to earn your first coins.')),
          for (final date in dates.take(14))
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Icon(
                  history[date] == 3 ? Icons.local_fire_department_rounded : Icons.check_circle_rounded,
                  color: history[date] == 3 ? SDESColors.amber : SDESColors.emerald),
              title: Text(DateFormat.yMMMd().format(DateTime.parse(date))),
              trailing: Text('+${history[date]}', style: SDESFonts.display(size: 16)),
            ),
        ])));
  }
}
