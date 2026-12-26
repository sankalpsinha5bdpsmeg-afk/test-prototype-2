import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:url_launcher/url_launcher.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:riodart/core/constants/app_constants.dart';
import 'package:riodart/services/app_state.dart';
import 'package:riodart/widgets/ad_widgets.dart';

class YoutubeHubScreen extends StatefulWidget {
  const YoutubeHubScreen({super.key});

  @override
  State<YoutubeHubScreen> createState() => _YoutubeHubScreenState();
}

class _YoutubeHubScreenState extends State<YoutubeHubScreen> {
  static String? extractVideoId(String url) {
    final trimmed = url.trim();
    final patterns = [
      RegExp(r'(?:v=|\/embed\/|youtu\.be\/|\/live\/)([a-zA-Z0-9_-]{11})'),
    ];
    for (final p in patterns) {
      final m = p.firstMatch(trimmed);
      if (m != null && m.groupCount >= 1) return m.group(1);
    }
    return null;
  }

  /// Verifies that a YouTube link is an educational / study video and NOT
  /// a Shorts clip, gaming stream, prank, vlog, or entertainment video.
  static Future<({bool ok, String title, String author, String reason})>
      verifyStudyVideo(String url) async {
    final lowerUrl = url.toLowerCase();
    if (lowerUrl.contains('/shorts/')) {
      return (
        ok: false,
        title: '',
        author: '',
        reason: 'YouTube Shorts are blocked. Add a full-length study lecture.',
      );
    }

    final videoId = extractVideoId(url);
    if (videoId == null) {
      return (
        ok: false,
        title: '',
        author: '',
        reason: 'Invalid YouTube link. Paste a valid video URL.',
      );
    }

    String title = '';
    String author = '';
    try {
      final oembed = Uri.parse(
        'https://www.youtube.com/oembed?url=https://www.youtube.com/watch?v=$videoId&format=json',
      );
      final resp = await http.get(oembed).timeout(const Duration(seconds: 7));
      if (resp.statusCode == 200) {
        final data = jsonDecode(resp.body) as Map<String, dynamic>;
        title = (data['title'] ?? '').toString().trim();
        author = (data['author_name'] ?? '').toString().trim();
      }
    } catch (_) {}

    final combined = '$title $author'.toLowerCase();

    const blockedKeywords = [
      'prank',
      'vlog',
      'roast',
      'gameplay',
      'bgmi',
      'free fire',
      'minecraft',
      'gta',
      'valorant',
      'standup',
      'comedy',
      'official music video',
      'lyrical video',
      'trailer',
      'teaser',
      'reaction',
      'unboxing',
      'challenge',
      'meme',
      'shorts',
      'funny',
      'highlights',
      'match',
      'ipl',
      'movie',
      'episode',
      'web series',
    ];

    for (final bad in blockedKeywords) {
      if (combined.contains(bad)) {
        return (
          ok: false,
          title: title,
          author: author,
          reason:
              'Blocked by Study Verifier: "$title" looks like entertainment ($bad), not a study lecture.',
        );
      }
    }

    const studyKeywords = [
      'lecture',
      'class',
      'chapter',
      'ncert',
      'icse',
      'cbse',
      'jee',
      'neet',
      'upsc',
      'gate',
      'sat',
      'physics',
      'chemistry',
      'math',
      'maths',
      'calculus',
      'algebra',
      'biology',
      'history',
      'geography',
      'civics',
      'economics',
      'computer',
      'coding',
      'programming',
      'python',
      'java',
      'flutter',
      'science',
      'english',
      'grammar',
      'literature',
      'one shot',
      'revision',
      'formula',
      'tutorial',
      'course',
      'exam',
      'board',
      'study',
      'notes',
      'explained',
      'theorem',
      'numericals',
      'pw',
      'physics wallah',
      'khan academy',
      'unacademy',
      'vedantu',
      'byju',
      'apni kaksha',
    ];

    final matchesStudy = studyKeywords.any((kw) => combined.contains(kw));
    if (title.isNotEmpty && !matchesStudy) {
      return (
        ok: false,
        title: title,
        author: author,
        reason:
            'Study Verifier could not confirm "$title" is a study lecture. Only verified educational videos are allowed.',
      );
    }

    return (
      ok: true,
      title: title.isNotEmpty ? title : 'Study Lecture',
      author: author,
      reason: '',
    );
  }

  void _showAddLectureDialog(BuildContext context, AppState state) {
    final linkCtrl = TextEditingController();
    final subjectCtrl = TextEditingController();
    final descCtrl = TextEditingController();
    bool checking = false;
    String? err;

    showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text(
            'Add Study Lecture',
            style: TextStyle(fontWeight: FontWeight.w900),
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Every link is checked by the Study Verifier so only educational videos can be added.',
                  style: TextStyle(fontSize: 12, height: 1.35),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: linkCtrl,
                  decoration: const InputDecoration(
                    labelText: 'YouTube lecture URL',
                    hintText: 'https://youtu.be/...',
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: subjectCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Subject (optional)',
                    hintText: 'e.g. Physics · Optics',
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: descCtrl,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    labelText: 'Lecture notes / description (optional)',
                    hintText: 'Key topics or timestamps...',
                  ),
                ),
                if (err != null) ...[
                  const SizedBox(height: 10),
                  Text(
                    err!,
                    style: const TextStyle(
                      color: AppColors.coral,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: checking ? null : () => Navigator.of(ctx).pop(),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: checking
                  ? null
                  : () async {
                      setDialogState(() {
                        checking = true;
                        err = null;
                      });
                      final res = await verifyStudyVideo(linkCtrl.text);
                      if (!ctx.mounted) return;
                      if (!res.ok) {
                        setDialogState(() {
                          checking = false;
                          err = res.reason;
                        });
                        return;
                      }
                      final vid = extractVideoId(linkCtrl.text) ?? '';
                      final thumb = vid.isNotEmpty
                          ? 'https://img.youtube.com/vi/$vid/hqdefault.jpg'
                          : '';
                      final builtDesc = descCtrl.text.trim().isNotEmpty
                          ? descCtrl.text.trim()
                          : (res.author.isNotEmpty
                              ? 'Channel: ${res.author}'
                              : '');
                      state.addLecture(
                        link: linkCtrl.text.trim(),
                        title: res.title,
                        subject: subjectCtrl.text.trim(),
                        thumbnailUrl: thumb,
                        description: builtDesc,
                      );
                      Navigator.of(ctx).pop();
                    },
              child: checking
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Verify & Add'),
            ),
          ],
        ),
      ),
    );
  }

  String _formatTimestamp(int seconds) {
    if (seconds <= 0) return 'Start';
    final h = seconds ~/ 3600;
    final m = (seconds % 3600) ~/ 60;
    final s = seconds % 60;
    if (h > 0) {
      return '$h:${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
    }
    return '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final state = AppStateScope.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = isDark ? AppColors.darkMint : AppColors.lightTeal;
    final surface = isDark ? AppColors.darkSurface : AppColors.lightSurface;
    final muted =
        isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;

    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 18, 16, 152),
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
                        fontSize: 31,
                        fontWeight: FontWeight.w900,
                        letterSpacing: -0.9,
                      ),
                    ),
                    SizedBox(height: 2),
                    Text(
                      'Verified lectures · Zero recommendations · Auto-resume',
                      style: TextStyle(fontSize: 12.5, color: Colors.grey),
                    ),
                  ],
                ),
              ),
              FilledButton.icon(
                onPressed: () => _showAddLectureDialog(context, state),
                icon: const Icon(Icons.add_rounded, size: 18),
                label: const Text('Add'),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (state.lectures.isEmpty)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  children: [
                    Icon(Icons.play_lesson_rounded, size: 42, color: accent),
                    const SizedBox(height: 12),
                    const Text(
                      'No study lectures saved yet',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Paste a YouTube lecture link. Riodart verifies it is educational, strips all recommended videos & other comments, and remembers your exact timestamp.',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 12.5, color: muted, height: 1.4),
                    ),
                    const SizedBox(height: 14),
                    FilledButton.icon(
                      onPressed: () => _showAddLectureDialog(context, state),
                      icon: const Icon(Icons.verified_rounded, size: 18),
                      label: const Text('Add Verified Lecture'),
                    ),
                  ],
                ),
              ),
            )
          else
            ...state.lectures.map((lec) {
              return Container(
                margin: const EdgeInsets.only(bottom: 12),
                decoration: BoxDecoration(
                  color: surface,
                  borderRadius: BorderRadius.circular(18),
                ),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => _DistractionFreePlayerScreen(lecture: lec),
                    ),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Row(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: lec.thumbnailUrl.isNotEmpty
                              ? Image.network(
                                  lec.thumbnailUrl,
                                  width: 108,
                                  height: 64,
                                  fit: BoxFit.cover,
                                  errorBuilder: (_, __, ___) => Container(
                                    width: 108,
                                    height: 64,
                                    color: accent.withAlpha(30),
                                    child: Icon(Icons.play_arrow_rounded,
                                        color: accent),
                                  ),
                                )
                              : Container(
                                  width: 108,
                                  height: 64,
                                  color: accent.withAlpha(30),
                                  child: Icon(Icons.play_arrow_rounded,
                                      color: accent),
                                ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                lec.title,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 14.5,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Row(
                                children: [
                                  if (lec.subject.isNotEmpty) ...[
                                    Flexible(
                                      child: Text(
                                        lec.subject,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 11.5,
                                          color: muted,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                  ],
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 7,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: accent.withAlpha(isDark ? 34 : 22),
                                      borderRadius: BorderRadius.circular(99),
                                    ),
                                    child: Text(
                                      lec.lastPositionSeconds > 0
                                          ? 'Resume ${_formatTimestamp(lec.lastPositionSeconds)}'
                                          : 'New',
                                      style: TextStyle(
                                        fontSize: 10.5,
                                        fontWeight: FontWeight.w800,
                                        color: accent,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          onPressed: () => state.deleteLecture(lec.id),
                          icon: Icon(Icons.delete_outline_rounded,
                              size: 20, color: muted),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }),
          const SizedBox(height: 12),
          const RiodartBannerAd(),
        ],
      ),
    );
  }
}

class _DistractionFreePlayerScreen extends StatefulWidget {
  final SavedLecture lecture;

  const _DistractionFreePlayerScreen({required this.lecture});

  @override
  State<_DistractionFreePlayerScreen> createState() =>
      _DistractionFreePlayerScreenState();
}

class _DistractionFreePlayerScreenState
    extends State<_DistractionFreePlayerScreen> {
  late final WebViewController _controller;
  final TextEditingController _commentCtrl = TextEditingController();
  int _currentSeconds = 0;
  String? _videoId;

  @override
  void initState() {
    super.initState();
    _currentSeconds = widget.lecture.lastPositionSeconds;
    _videoId = _YoutubeHubScreenState.extractVideoId(widget.lecture.link);

    final startAt = _currentSeconds;
    final html = '''
<!DOCTYPE html>
<html>
<head>
  <meta name="viewport" content="width=device-width, initial-scale=1.0, maximum-scale=1.0">
  <style>
    html, body { margin: 0; padding: 0; background: #000; width: 100%; height: 100%; overflow: hidden; }
    #player { width: 100%; height: 100%; }
  </style>
</head>
<body>
  <div id="player"></div>
  <script src="https://www.youtube.com/iframe_api"></script>
  <script>
    var player;
    function onYouTubeIframeAPIReady() {
      player = new YT.Player('player', {
        videoId: '${_videoId ?? ''}',
        playerVars: {
          autoplay: 1,
          rel: 0,
          modestbranding: 1,
          fs: 1,
          playsinline: 1,
          iv_load_policy: 3,
          start: $startAt
        },
        events: {
          'onStateChange': function(e) {
            if (e.data === YT.PlayerState.ENDED) {
              // Immediately reset to prevent end-screen recommendations
              player.seekTo(0);
              player.pauseVideo();
            }
          }
        }
      });
      setInterval(function() {
        if (player && typeof player.getCurrentTime === 'function') {
          var t = Math.floor(player.getCurrentTime());
          if (window.RiodartProgress) {
            window.RiodartProgress.postMessage(String(t));
          }
        }
      }, 3000);
    }
  </script>
</body>
</html>
''';

    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(Colors.black)
      ..addJavaScriptChannel(
        'RiodartProgress',
        onMessageReceived: (msg) {
          final secs = int.tryParse(msg.message) ?? 0;
          if (secs > 0 && mounted) {
            _currentSeconds = secs;
            AppStateScope.of(context)
                .updateLectureProgress(widget.lecture.id, secs);
          }
        },
      )
      ..setNavigationDelegate(
        NavigationDelegate(
          onNavigationRequest: (req) {
            // Block any tap that tries to navigate to recommended videos or YouTube feed
            final u = req.url.toLowerCase();
            if (u.startsWith('about:blank') ||
                u.contains('youtube.com/embed/') ||
                u.contains('youtube-nocookie.com/embed/')) {
              return NavigationDecision.navigate;
            }
            return NavigationDecision.prevent;
          },
        ),
      )
      ..loadHtmlString(html, baseUrl: 'https://www.youtube-nocookie.com');
  }

  @override
  void dispose() {
    _commentCtrl.dispose();
    super.dispose();
  }

  Future<void> _submitWriteOnlyComment() async {
    final text = _commentCtrl.text.trim();
    if (text.isEmpty || _videoId == null) return;
    await Clipboard.setData(ClipboardData(text: text));
    if (!mounted) return;
    _commentCtrl.clear();
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          'Comment copied! Opening YouTube to post (other comments stay hidden inside Riodart).',
        ),
      ),
    );
    final uri = Uri.parse('https://www.youtube.com/watch?v=$_videoId');
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = isDark ? AppColors.darkMint : AppColors.lightTeal;
    final surface = isDark ? AppColors.darkSurface : AppColors.lightSurface;
    final muted =
        isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;

    return PopScope(
      onPopInvokedWithResult: (_, __) {
        if (_currentSeconds > 0) {
          AppStateScope.of(context)
              .updateLectureProgress(widget.lecture.id, _currentSeconds);
        }
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(
            widget.lecture.title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
          ),
        ),
        body: Column(
          children: [
            AspectRatio(
              aspectRatio: 16 / 9,
              child: WebViewWidget(controller: _controller),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  Text(
                    widget.lecture.title,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w900,
                      letterSpacing: -0.3,
                    ),
                  ),
                  if (widget.lecture.subject.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      widget.lecture.subject,
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: accent,
                      ),
                    ),
                  ],
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: surface,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Description',
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          widget.lecture.description.isNotEmpty
                              ? widget.lecture.description
                              : 'Distraction-free study lecture. Progress is saved automatically every few seconds so you can resume right where you left off.',
                          style: TextStyle(
                            fontSize: 13,
                            color: muted,
                            height: 1.45,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  // Write-only comment box (never displays other people's comments)
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: surface,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Row(
                          children: [
                            Icon(Icons.mode_comment_outlined, size: 17),
                            SizedBox(width: 7),
                            Text(
                              'Post a Question / Comment',
                              style: TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Other people’s comments and recommended videos are hidden to keep you focused.',
                          style: TextStyle(fontSize: 11.5, color: muted),
                        ),
                        const SizedBox(height: 10),
                        TextField(
                          controller: _commentCtrl,
                          maxLines: 2,
                          decoration: const InputDecoration(
                            hintText: 'Write a doubt or comment for YouTube...',
                          ),
                        ),
                        const SizedBox(height: 10),
                        Align(
                          alignment: Alignment.centerRight,
                          child: FilledButton.icon(
                            onPressed: _submitWriteOnlyComment,
                            icon: const Icon(Icons.send_rounded, size: 16),
                            label: const Text('Post to YouTube'),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
