import 'package:flutter/material.dart';
import 'package:riodart/core/constants/app_constants.dart';
import 'package:riodart/services/app_state.dart';
import 'package:riodart/services/native_bridge.dart';

class YoutubeHubScreen extends StatelessWidget {
  const YoutubeHubScreen({super.key});

  void _showAddLectureDialog(BuildContext context, AppState state) {
    final linkCtrl = TextEditingController();
    final titleCtrl = TextEditingController();
    final subjectCtrl = TextEditingController();

    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Add Study Video'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: linkCtrl,
              keyboardType: TextInputType.url,
              decoration: const InputDecoration(
                labelText: 'YouTube Link *',
                hintText: 'https://youtu.be/...',
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: titleCtrl,
              decoration: const InputDecoration(
                labelText: 'Title (optional)',
                hintText: 'Electrostatics Lecture 2',
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: subjectCtrl,
              decoration: const InputDecoration(
                labelText: 'Subject (optional)',
                hintText: 'Physics',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              if (linkCtrl.text.trim().isEmpty) return;
              state.addLecture(
                link: linkCtrl.text,
                title: titleCtrl.text,
                subject: subjectCtrl.text,
              );
              Navigator.of(ctx).pop();
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = AppStateScope.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = isDark ? AppColors.darkMint : AppColors.lightTeal;
    final muted =
        isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;

    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 140),
        children: [
          Row(
            children: [
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Study Hub',
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w900,
                        letterSpacing: -0.5,
                      ),
                    ),
                    Text(
                      'Direct study links without the Shorts feed trap.',
                      style: TextStyle(fontSize: 12.5),
                    ),
                  ],
                ),
              ),
              FilledButton.icon(
                onPressed: () => _showAddLectureDialog(context, state),
                icon: const Icon(Icons.add_rounded, size: 18),
                label: const Text('Add'),
                style: FilledButton.styleFrom(
                  minimumSize: const Size(0, 40),
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          const Text(
            'Ambient Soundscapes',
            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: AppConstants.focusMusicTracks.map((track) {
                final sel = state.selectedFocusMusic == track;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(track),
                    selected: sel,
                    onSelected: (_) => state.selectFocusMusic(track),
                  ),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 18),
          const Text(
            'Saved Lectures',
            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          if (state.lectures.isEmpty)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  children: [
                    Icon(Icons.play_lesson_outlined, size: 40, color: accent),
                    const SizedBox(height: 10),
                    const Text(
                      'No lectures saved yet',
                      style: TextStyle(fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Paste any YouTube study link here so you can jump straight to class without browsing recommendations.',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 12.5, color: muted),
                    ),
                  ],
                ),
              ),
            )
          else
            ...state.lectures.map(
              (lec) => Card(
                margin: const EdgeInsets.only(bottom: 10),
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor: accent.withAlpha(32),
                    child: Icon(Icons.play_arrow_rounded, color: accent),
                  ),
                  title: Text(
                    lec.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                  subtitle: Text(
                    lec.subject.isNotEmpty ? lec.subject : lec.link,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 12, color: muted),
                  ),
                  trailing: IconButton(
                    icon: const Icon(Icons.delete_outline_rounded, size: 20),
                    onPressed: () => state.deleteLecture(lec.id),
                  ),
                  onTap: () => NativeBridge.openExternalUrl(lec.link),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
