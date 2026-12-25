import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart' hide AppState;
import 'package:webview_flutter/webview_flutter.dart';
import 'package:riodart/core/constants/app_constants.dart';
import 'package:riodart/services/app_state.dart';
import 'package:riodart/services/native_bridge.dart';
import 'package:riodart/widgets/ad_widgets.dart';

typedef HubJsonMap = Map<String, dynamic>;

String? _extractYoutubeId(String raw) {
  final input = raw.trim();
  final uri = Uri.tryParse(input);
  if (uri == null) return null;
  if (uri.host.contains('youtu.be') && uri.pathSegments.isNotEmpty) {
    return uri.pathSegments.first;
  }
  final v = uri.queryParameters['v'];
  if (v != null && v.isNotEmpty) return v;
  if (uri.pathSegments.length >= 2) {
    final first = uri.pathSegments.first;
    if (first == 'shorts' || first == 'embed' || first == 'live') {
      return uri.pathSegments[1];
    }
  }
  return null;
}

class YoutubeHubScreen extends StatelessWidget {
  const YoutubeHubScreen({super.key});

  Future<HubJsonMap?> _fetchOembed(String url) async {
    HttpClient? client;
    try {
      client = HttpClient()..connectionTimeout = const Duration(seconds: 6);
      final req = await client.getUrl(
        Uri.parse(
          'https://www.youtube.com/oembed?url=${Uri.encodeComponent(url)}&format=json',
        ),
      );
      final res = await req.close();
      if (res.statusCode != 200) return null;
      final body = await res.transform(utf8.decoder).join();
      return HubJsonMap.from(jsonDecode(body) as Map);
    } catch (_) {
      return null;
    } finally {
      client?.close();
    }
  }

  void _showAddLectureDialog(BuildContext context, AppState state) {
    final linkCtrl = TextEditingController();
    final titleCtrl = TextEditingController();
    final subjectCtrl = TextEditingController();
    bool fetching = false;

    showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => AlertDialog(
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
                  labelText: 'Title (auto-fetched if blank)',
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
              onPressed: fetching ? null : () => Navigator.of(ctx).pop(),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: fetching
                  ? null
                  : () async {
                      final link = linkCtrl.text.trim();
                      if (link.isEmpty) return;
                      setModalState(() => fetching = true);
                      String title = titleCtrl.text.trim();
                      String thumb = '';
                      if (title.isEmpty) {
                        final meta = await _fetchOembed(link);
                        if (meta != null) {
                          title = meta['title']?.toString() ?? '';
                          thumb = meta['thumbnail_url']?.toString() ?? '';
                        }
                      }
                      final vidId = _extractYoutubeId(link);
                      if (thumb.isEmpty && vidId != null) {
                        thumb = 'https://img.youtube.com/vi/$vidId/hqdefault.jpg';
                      }
                      state.addLecture(
                        link: link,
                        title: title,
                        subject: subjectCtrl.text,
                        thumbnailUrl: thumb,
                      );
                      if (ctx.mounted) Navigator.of(ctx).pop();
                    },
              child: fetching
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Save'),
            ),
          ],
        ),
      ),
    );
  }

  void _openPlayer(BuildContext context, SavedLecture lec) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => InAppLecturePlayerScreen(lecture: lec),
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
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 148),
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Study Hub',
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w900,
                        letterSpacing: -0.5,
                      ),
                    ),
                    Text(
                      'Watch lectures inside Riodart — zero Shorts or feed.',
                      style: TextStyle(fontSize: 12.5, color: muted),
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
          const SizedBox(height: 14),

          // Offline Focus Audio Synth Card (Brown, Pink, Alpha, Beta, Rain, Forest, Library)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.headphones_rounded, color: accent, size: 20),
                      const SizedBox(width: 8),
                      const Expanded(
                        child: Text(
                          'Focus Soundscapes (Offline)',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      IconButton(
                        onPressed: state.toggleFocusMusic,
                        icon: Icon(
                          state.isFocusMusicPlaying
                              ? Icons.pause_circle_filled_rounded
                              : Icons.play_circle_fill_rounded,
                          color: accent,
                          size: 30,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: AppConstants.focusMusicTracks.map((track) {
                      return ChoiceChip(
                        label: Text(track),
                        selected: state.selectedFocusMusic == track,
                        onSelected: (_) => state.selectFocusMusic(track),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      const Icon(Icons.volume_down_rounded, size: 18),
                      Expanded(
                        child: Slider(
                          value: state.focusAudioVolume,
                          onChanged: state.setFocusAudioVolume,
                        ),
                      ),
                      const Icon(Icons.volume_up_rounded, size: 18),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),

          // Native Ad in Study Hub
          const RiodartNativeAd(templateType: TemplateType.small),
          const SizedBox(height: 16),

          const Text(
            'Saved Lectures',
            style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: 8),
          if (state.lectures.isEmpty)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  children: [
                    Icon(Icons.ondemand_video_rounded, size: 38, color: accent),
                    const SizedBox(height: 10),
                    const Text(
                      'No lectures saved yet',
                      style: TextStyle(fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Add any YouTube lecture URL to watch it right inside Riodart without distractions.',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 12.5, color: muted),
                    ),
                  ],
                ),
              ),
            )
          else
            ...state.lectures.map(
              (lec) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Card(
                  clipBehavior: Clip.antiAlias,
                  child: ListTile(
                    leading: lec.thumbnailUrl.isNotEmpty
                        ? ClipRRect(
                            borderRadius: BorderRadius.circular(10),
                            child: Image.network(
                              lec.thumbnailUrl,
                              width: 58,
                              height: 42,
                              fit: BoxFit.cover,
                              errorBuilder: (_, __, ___) => CircleAvatar(
                                backgroundColor: accent.withAlpha(32),
                                child: Icon(Icons.play_arrow_rounded,
                                    color: accent),
                              ),
                            ),
                          )
                        : CircleAvatar(
                            backgroundColor: accent.withAlpha(32),
                            child: Icon(Icons.play_arrow_rounded,
                                color: accent),
                          ),
                    title: Text(
                      lec.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                    subtitle: Text(
                      lec.subject.isNotEmpty
                          ? lec.subject
                          : 'Tap to play inside Riodart',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 12, color: muted),
                    ),
                    trailing: IconButton(
                      icon: const Icon(Icons.delete_outline_rounded, size: 20),
                      onPressed: () => state.deleteLecture(lec.id),
                    ),
                    onTap: () => _openPlayer(context, lec),
                  ),
                ),
              ),
            ),
          const SizedBox(height: 12),
          const RiodartBannerAd(),
        ],
      ),
    );
  }
}

/// Distraction-free in-app player:
/// Uses hosted yt-dlp API if YTDLP_API_URL dart-define is set; otherwise loads clean youtube-nocookie embed inside WebView.
class InAppLecturePlayerScreen extends StatefulWidget {
  final SavedLecture lecture;

  const InAppLecturePlayerScreen({super.key, required this.lecture});

  @override
  State<InAppLecturePlayerScreen> createState() =>
      _InAppLecturePlayerScreenState();
}

class _InAppLecturePlayerScreenState extends State<InAppLecturePlayerScreen> {
  WebViewController? _controller;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _initPlayer();
  }

  Future<String?> _tryResolveYtdlpStream(String videoUrl) async {
    if (AppConstants.ytdlpApiUrl.isEmpty) return null;
    HttpClient? client;
    try {
      client = HttpClient()..connectionTimeout = const Duration(seconds: 8);
      final req = await client.getUrl(
        Uri.parse(
          '${AppConstants.ytdlpApiUrl}?url=${Uri.encodeComponent(videoUrl)}',
        ),
      );
      final res = await req.close();
      if (res.statusCode != 200) return null;
      final body = await res.transform(utf8.decoder).join();
      final map = HubJsonMap.from(jsonDecode(body) as Map);
      return map['streamUrl']?.toString();
    } catch (_) {
      return null;
    } finally {
      client?.close();
    }
  }

  Future<void> _initPlayer() async {
    final directStream = await _tryResolveYtdlpStream(widget.lecture.link);
    final videoId = _extractYoutubeId(widget.lecture.link);

    String html;
    if (directStream != null && directStream.isNotEmpty) {
      html = '''
<!DOCTYPE html>
<html>
<head><meta name="viewport" content="width=device-width,initial-scale=1.0"></head>
<body style="margin:0;background:#070D11;display:flex;align-items:center;justify-content:center;height:100vh;">
  <video src="$directStream" controls autoplay playsinline style="width:100%;max-height:100vh;background:#000;"></video>
</body>
</html>''';
    } else if (videoId != null && videoId.isNotEmpty) {
      html = '''
<!DOCTYPE html>
<html>
<head><meta name="viewport" content="width=device-width,initial-scale=1.0"></head>
<body style="margin:0;background:#070D11;display:flex;align-items:center;justify-content:center;height:100vh;">
  <iframe
    src="https://www.youtube-nocookie.com/embed/$videoId?rel=0&modestbranding=1&playsinline=1&autoplay=1"
    style="width:100%;height:100%;border:0;"
    allow="autoplay; encrypted-media; fullscreen; picture-in-picture"
    allowfullscreen>
  </iframe>
</body>
</html>''';
    } else {
      if (mounted) {
        setState(() {
          _loading = false;
          _error = 'Could not extract a playable YouTube video ID from this link.';
        });
      }
      return;
    }

    final ctrl = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(const Color(0xFF070D11))
      ..setNavigationDelegate(
        NavigationDelegate(
          onPageFinished: (_) {
            if (mounted) setState(() => _loading = false);
          },
        ),
      )
      ..loadHtmlString(html, baseUrl: 'https://www.youtube-nocookie.com');

    if (mounted) {
      setState(() => _controller = ctrl);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.darkBg,
      appBar: AppBar(
        backgroundColor: AppColors.darkBg,
        foregroundColor: AppColors.darkTextPrimary,
        title: Text(
          widget.lecture.title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        actions: [
          IconButton(
            tooltip: 'Open externally',
            onPressed: () => NativeBridge.openExternalUrl(widget.lecture.link),
            icon: const Icon(Icons.open_in_new_rounded),
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: _error != null
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            _error!,
                            textAlign: TextAlign.center,
                            style: const TextStyle(color: Colors.white),
                          ),
                          const SizedBox(height: 12),
                          FilledButton(
                            onPressed: () =>
                                NativeBridge.openExternalUrl(widget.lecture.link),
                            child: const Text('Open Link'),
                          ),
                        ],
                      ),
                    ),
                  )
                : Stack(
                    children: [
                      if (_controller != null)
                        WebViewWidget(controller: _controller!),
                      if (_loading)
                        const Center(child: CircularProgressIndicator()),
                    ],
                  ),
          ),
          const Padding(
            padding: EdgeInsets.all(12),
            child: RiodartBannerAd(),
          ),
        ],
      ),
    );
  }
}
