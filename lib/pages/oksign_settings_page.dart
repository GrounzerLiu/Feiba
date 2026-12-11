import 'package:flutter/material.dart';

import '../state/app_state.dart';
import '../widgets/common.dart';

/// 一键签到设置：慢速签到、官方签到、失败停止与自动签到时间（对照 TiebaLite OKSignSettingsPage；
/// 自动签到需后台调度，桌面端暂仅保存设置，签到仍手动触发）。
class OksignSettingsPage extends StatelessWidget {
  const OksignSettingsPage({super.key});

  Future<void> _showTimePicker(BuildContext context, FeibaState state) async {
    final current = state.autoSignTime.split(':');
    final initial = TimeOfDay(hour: int.tryParse(current.first) ?? 8, minute: current.length > 1 ? int.tryParse(current[1]) ?? 0 : 0);
    final picked = await showTimePicker(context: context, initialTime: initial);
    if (picked == null || !context.mounted) return;
    state.setAutoSignTime('${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}');
  }

  @override
  Widget build(BuildContext context) {
    final state = FeibaScope.of(context);
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('一键签到')),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 24),
        children: <Widget>[
          const SectionTitle('签到'),
          Card(
            margin: const EdgeInsets.symmetric(horizontal: 12),
            child: Column(
              children: <Widget>[
                SwitchListTile(
                  secondary: const Icon(Icons.speed_outlined),
                  title: const Text('慢速签到'),
                  subtitle: const Text('逐个吧间隔签到，降低被拦截风险'),
                  value: state.oksignSlowMode,
                  onChanged: state.setOksignSlowMode,
                ),
                const Divider(height: 1, indent: 56),
                SwitchListTile(
                  secondary: const Icon(Icons.verified_outlined),
                  title: const Text('使用官方一键签到'),
                  subtitle: const Text('使用官方签到通道一次签全部关注吧'),
                  value: state.oksignUseOfficial,
                  onChanged: state.setOksignUseOfficial,
                ),
                const Divider(height: 1, indent: 56),
                SwitchListTile(
                  secondary: const Icon(Icons.stop_circle_outlined),
                  title: const Text('签到失败自动停止'),
                  subtitle: const Text('任一吧签到失败后停止后续签到'),
                  value: state.oksignFailAutoStop,
                  onChanged: state.setOksignFailAutoStop,
                ),
              ],
            ),
          ),
          const SectionTitle('自动签到'),
          Card(
            margin: const EdgeInsets.symmetric(horizontal: 12),
            child: Column(
              children: <Widget>[
                SwitchListTile(
                  secondary: const Icon(Icons.alarm_outlined),
                  title: const Text('自动签到'),
                  subtitle: Text(state.autoSignEnabled ? '自动签到已开启' : '自动签到'),
                  value: state.autoSignEnabled,
                  onChanged: state.setAutoSignEnabled,
                ),
                const Divider(height: 1, indent: 56),
                ListTile(
                  leading: const Icon(Icons.schedule_outlined),
                  title: const Text('自动签到时间'),
                  subtitle: Text(state.autoSignTime),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => _showTimePicker(context, state),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
            child: Text('自动签到需后台调度支持，桌面端暂仅保存设置，签到仍需手动触发。', style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
          ),
        ],
      ),
    );
  }
}
