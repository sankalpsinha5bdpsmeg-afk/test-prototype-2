import 'package:flutter/material.dart';
import 'package:riodart/core/constants/app_constants.dart';
import 'package:riodart/services/app_state.dart';

class YoutubeHubScreen extends StatelessWidget {
  const YoutubeHubScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = AppStateScope.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final surface = isDark ? AppColors.darkSurface : AppColors.lightSurface;
    final border = isDark ? AppColors.darkBorder : AppColors.lightBorder;
    final muted =
        isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 152),
      children: [
        Row(
          children: [
            const Expanded(
              child: Text(
                'YouTube Hub',
                style: TextStyle(fontSize: 23, fontWeight: FontWeight.w800),
              ),
            ),
            FilledButton.tonalIcon(
              onPressed: () => _showAddLectureDialog(context, state),
              icon: const Icon(Icons.add_rounded, size: 18),
              label: const Text('Add Link'),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          'Paste YouTube study video links for a distraction-free queue.',
          style: TextStyle(fontSize: 13, color: muted),
        ),
        const SizedBox(height: 16),
        if (state.lectures.isEmpty)
          Container(
            padding: const EdgeInsets.all(28),
            decoration: BoxDecoration(
              color: surface,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: border),
            ),
            child: Column(
              children: [
                Icon(Icons.link_rounded, size: 38, color: muted),
                const SizedBox(height: 10),
                const Text(
                  'No study links saved yet',
                  style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 4),
                Text(
                  'Tap Add Link and paste any YouTube lecture URL.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 12.5, color: muted),
                ),
              ],
            ),
          )
        else
          ...state.lectures.map((item) => Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: surface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: border),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 48,
                      height: 44,
                      decoration: BoxDecoration(
                        color: AppColors.coral.withAlpha(26),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(Icons.play_circle_fill_rounded,
                          color: AppColors.coral, size: 26),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            item.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                fontWeight: FontWeight.w700, fontSize: 13.5),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            item.subject.isEmpty
                                ? item.link
                                : '${item.subject} · ${item.link}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(fontSize: 11.5, color: muted),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: 'Remove',
                      onPressed: () => state.deleteLecture(item.id),
                      icon: const Icon(Icons.delete_outline_rounded, size: 19),
                    ),
                  ],
                ),
              )),
      ],
    );
  }

  void _showAddLectureDialog(BuildContext context, AppState state) {
    final linkCtrl = TextEditingController();
    final titleCtrl = TextEditingController();
    final subjectCtrl = TextEditingController();
    String? linkError;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setD) => AlertDialog(
          title: const Text('Add Study Video'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: linkCtrl,
                autofocus: true,
                keyboardType: TextInputType.url,
                decoration: InputDecoration(
                  labelText: 'YouTube Link *',
                  hintText: 'https://youtube.com/watch?v=...',
                  errorText: linkError,
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: titleCtrl,
                decoration: const InputDecoration(
                  labelText: 'Title (optional)',
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: subjectCtrl,
                decoration: const InputDecoration(
                  labelText: 'Subject (optional)',
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                final raw = linkCtrl.text.trim();
                if (raw.isEmpty ||
                    (!raw.contains('youtu') && !raw.startsWith('http'))) {
                  setD(() => linkError = 'Paste a valid YouTube link');
                  return;
                }
                state.addLecture(
                  link: raw,
                  title: titleCtrl.text,
                  subject: subjectCtrl.text,
                );
                Navigator.pop(ctx);
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
  }
}
