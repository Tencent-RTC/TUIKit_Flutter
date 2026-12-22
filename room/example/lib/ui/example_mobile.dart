import 'package:flutter/material.dart';

class ExampleMobile extends StatelessWidget {
  const ExampleMobile({
    super.key,
    required this.onQuickMeeting,
    required this.joinField,
  });

  final VoidCallback? onQuickMeeting;
  final Widget joinField;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
      children: [
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Meetings',
                  style: text.headlineMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 20),
                _Section(
                  title: 'Start a meeting',
                  child: FilledButton.icon(
                    onPressed: onQuickMeeting,
                    icon: const Icon(Icons.videocam_outlined),
                    label: const Text('Quick meeting'),
                  ),
                ),
                const SizedBox(height: 12),
                _Section(title: 'Join by room ID', child: joinField),
                const SizedBox(height: 12),
                const Card.filled(
                  margin: EdgeInsets.zero,
                  color: Colors.white,
                  child: ListTile(
                    enabled: false,
                    leading: Icon(Icons.calendar_today_outlined),
                    title: Text('Schedule'),
                    subtitle: Text('Available on desktop only'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Card.filled(
      margin: EdgeInsets.zero,
      color: Colors.white,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 12,
          children: [
            Text(title, style: Theme.of(context).textTheme.titleMedium),
            child,
          ],
        ),
      ),
    );
  }
}
