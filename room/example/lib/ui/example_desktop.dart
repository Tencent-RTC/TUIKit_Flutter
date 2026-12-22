import 'package:flutter/material.dart';

class ExampleDesktop extends StatelessWidget {
  const ExampleDesktop({
    super.key,
    required this.preview,
    required this.scheduleList,
    required this.joinField,
    required this.onQuickMeeting,
    required this.onSchedule,
  });

  final Widget preview;
  final Widget scheduleList;
  final Widget joinField;
  final VoidCallback? onQuickMeeting;
  final VoidCallback? onSchedule;

  @override
  Widget build(BuildContext context) {
    final actions = _meetingActions(context);
    return LayoutBuilder(
      builder: (context, bounds) {
        final wide = bounds.maxWidth >= 900;
        final padding = wide ? 24.0 : 16.0;
        final height = (bounds.maxHeight - 2 * padding)
            .clamp(580.0, 820.0)
            .toDouble();
        return SingleChildScrollView(
          padding: EdgeInsets.all(padding),
          child: Center(
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: wide ? 1260 : 640),
              child: wide
                  ? SizedBox(
                      height: height,
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        spacing: 20,
                        children: [
                          Expanded(flex: 11, child: preview),
                          Expanded(
                            flex: 10,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              spacing: 16,
                              children: [
                                actions,
                                Expanded(child: scheduleList),
                              ],
                            ),
                          ),
                        ],
                      ),
                    )
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      spacing: 16,
                      children: [
                        SizedBox(height: 400, child: preview),
                        actions,
                        SizedBox(height: 360, child: scheduleList),
                      ],
                    ),
            ),
          ),
        );
      },
    );
  }

  Widget _meetingActions(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 12,
          children: [
            Text(
              'Meeting actions',
              style: Theme.of(
                context,
              ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w600),
            ),
            FilledButton.icon(
              onPressed: onQuickMeeting,
              icon: const Icon(Icons.videocam_outlined),
              label: const Text('Quick meeting'),
            ),
            joinField,
            OutlinedButton.icon(
              onPressed: onSchedule,
              icon: const Icon(Icons.calendar_today_outlined),
              label: const Text('Schedule'),
            ),
          ],
        ),
      ),
    );
  }
}
