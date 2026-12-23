import 'package:flutter/material.dart';
import 'package:riodart/core/constants/app_constants.dart';
import 'package:riodart/services/app_state.dart';

class YoutubeHubScreen extends StatelessWidget {
  const YoutubeHubScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = AppStateScope.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardColor = isDark ? const Color(0xFF142733) : AppColors.lightSurface;
    final muted =
        isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 120),
      children: [
        Row(
          children: [
            const Expanded(
              child: Text(
                'YouTube Learning Hub',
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
        const SizedBox(height: 6),
        Text(
          'Paste YouTube study video links for a distraction-free queue.',
          style: TextStyle(color: muted),
        ),
        const SizedBox(height: 16),
        if (state.lectures.isEmpty)
          Container(
            padding: const EdgeInsets.all(28),
            decoration: BoxDecoration(
              color: cardColor,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: (isDark ? Colors.white : Colors.black).withAlpha(14),
              ),
            ),
            child: Column(
              children: [
                Icon(Icons.link_rounded, size: 40, color: muted),
                const SizedBox(height: 10),
                const Text(
                  'No study links added yet',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 6),
                Text(
                  'Tap Add Link and paste any YouTube lecture URL.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 13, color: muted),
                ),
              ],
            ),
          )
        else
          ...state.lectures.map((item) {
            return Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: cardColor,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: (isDark ? Colors.white : Colors.black).withAlpha(14),
                ),
              ),
              child: Row(
                children: [
                  Container(
                    width: 56,
                    height: 46,
                    decoration: BoxDecoration(
                      color: AppColors.coral.withAlpha(32),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.play_circle_fill_rounded,
                      color: AppColors.coral,
                      size: 28,
                    ),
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
                            fontWeight: FontWeight.w700,
                            fontSize: 14,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          item.subject.isEmpty
                              ? item.link
                              : '${item.subject} • ${item.link}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontSize: 12, color: muted),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Delete video',
                    onPressed: () => state.deleteLecture(item.id),
                    icon: const Icon(Icons.delete_outline_rounded, size: 20),
                  ),
                ],
              ),
            );
          }),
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
        builder: (ctx, setDialogState) => AlertDialog(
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
                  hintText: 'Leave blank to use link',
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: subjectCtrl,
                decoration: const InputDecoration(
                  labelText: 'Subject (optional)',
                  hintText: 'e.g., Physics, Maths',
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
                  setDialogState(() {
                    linkError = 'Please paste a valid YouTube link';
                  });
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
