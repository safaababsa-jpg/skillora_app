import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:video_player/video_player.dart';
import '../../core/app_colors.dart';
import '../../core/data/mock_data.dart';
import '../../core/l10n/app_strings.dart';
import '../../core/models/course.dart';
import '../../core/repositories/storage_repository.dart';
import '../../core/widgets/app_back_button.dart';
import '../../core/widgets/course_widgets.dart';
import '../../core/widgets/lesson_widgets.dart';

/// الشاشة 12: مشغل الفيديو
/// الدروس الحقيقية (من Supabase): مشغل حقيقي برابط مؤقت يمنحه السيرفر للمشتري فقط.
/// الدروس التجريبية: مشغل محاكاة.
class VideoLessonScreen extends StatefulWidget {
  final Course course;
  final Lesson lesson;
  const VideoLessonScreen({
    super.key,
    required this.course,
    required this.lesson,
  });

  @override
  State<VideoLessonScreen> createState() => _VideoLessonScreenState();
}

class _VideoLessonScreenState extends State<VideoLessonScreen> {
  Timer? _timer;
  bool _playing = false;
  double _pos = 0;
  double _speed = 1;
  String _quality = 'auto';

  double get _total => widget.lesson.minutes * 60.0;

  void _toggle() {
    if (_playing) {
      _timer?.cancel();
      setState(() => _playing = false);
    } else {
      setState(() => _playing = true);
      _timer = Timer.periodic(const Duration(seconds: 1), (t) {
        if (!mounted) {
          t.cancel();
          return;
        }
        setState(() {
          _pos = math.min(_total, _pos + _speed);
          if (_pos >= _total) {
            _playing = false;
            t.cancel();
          }
        });
      });
    }
  }

  void _seek(double delta) {
    setState(() => _pos = (_pos + delta).clamp(0.0, _total).toDouble());
  }

  String _fmt(double s) {
    final m = (s ~/ 60).toString().padLeft(2, '0');
    final sec = (s.toInt() % 60).toString().padLeft(2, '0');
    return '$m:$sec';
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final course = widget.course;
    final lesson = widget.lesson;
    final cat = categoryById(course.categoryId);
    final primary = Theme.of(context).colorScheme.primary;

    return Scaffold(
      appBar: AppBar(
        leading: AppBackButton(fallback: '/course/${course.id}'),
        title: Text(course.title),
      ),
      body: Column(
        children: [
          // المشغل
          lesson.filePath != null
              ? _RealVideoPlayer(lesson: lesson)
              : AspectRatio(
            aspectRatio: 16 / 9,
            child: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    cat.color,
                    Color.lerp(cat.color, Colors.black, 0.75)!,
                  ],
                ),
              ),
              child: Stack(
                children: [
                  // أزرار التحكم
                  Center(
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          iconSize: 34,
                          color: Colors.white,
                          icon: const Icon(Icons.replay_10_rounded),
                          onPressed: () => _seek(-10),
                        ),
                        const SizedBox(width: 12),
                        InkWell(
                          onTap: _toggle,
                          customBorder: const CircleBorder(),
                          child: Container(
                            width: 64,
                            height: 64,
                            decoration: const BoxDecoration(
                              color: AppColors.accent,
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              _playing
                                  ? Icons.pause_rounded
                                  : Icons.play_arrow_rounded,
                              color: Colors.white,
                              size: 40,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        IconButton(
                          iconSize: 34,
                          color: Colors.white,
                          icon: const Icon(Icons.forward_10_rounded),
                          onPressed: () => _seek(10),
                        ),
                      ],
                    ),
                  ),
                  // الجودة والسرعة
                  PositionedDirectional(
                    top: 8,
                    end: 8,
                    child: Row(
                      children: [
                        PopupMenuButton<String>(
                          tooltip: context.tr('quality'),
                          onSelected: (v) => setState(() => _quality = v),
                          itemBuilder: (_) => [
                            for (final q in const [
                              'auto',
                              '1080p',
                              '720p',
                              '480p',
                              '360p',
                            ])
                              PopupMenuItem(
                                value: q,
                                child: Text(
                                  q == 'auto' ? context.tr('auto') : q,
                                ),
                              ),
                          ],
                          child: _Pill(
                            text: _quality == 'auto'
                                ? 'HD • ${context.tr('auto')}'
                                : _quality,
                          ),
                        ),
                        const SizedBox(width: 6),
                        PopupMenuButton<double>(
                          tooltip: context.tr('speed'),
                          onSelected: (v) => setState(() => _speed = v),
                          itemBuilder: (_) => [
                            for (final v in const [0.75, 1.0, 1.25, 1.5, 2.0])
                              PopupMenuItem(value: v, child: Text('${v}x')),
                          ],
                          child: _Pill(text: '${_speed}x'),
                        ),
                      ],
                    ),
                  ),
                  // شارة الحماية
                  PositionedDirectional(
                    top: 8,
                    start: 8,
                    child: _Pill(
                      icon: Icons.shield_rounded,
                      text: context.tr('protectedShort'),
                    ),
                  ),
                  // شريط التقدم
                  PositionedDirectional(
                    start: 12,
                    end: 12,
                    bottom: 2,
                    child: Directionality(
                      textDirection: TextDirection.ltr,
                      child: Row(
                        children: [
                          Text(
                            _fmt(_pos),
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 11,
                            ),
                          ),
                          Expanded(
                            child: SliderTheme(
                              data: SliderTheme.of(context).copyWith(
                                trackHeight: 3,
                                thumbShape: const RoundSliderThumbShape(
                                  enabledThumbRadius: 6,
                                ),
                                overlayShape: const RoundSliderOverlayShape(
                                  overlayRadius: 12,
                                ),
                              ),
                              child: Slider(
                                value: _pos.clamp(0.0, _total).toDouble(),
                                min: 0,
                                max: _total,
                                activeColor: AppColors.accent,
                                inactiveColor: Colors.white30,
                                onChanged: (v) => setState(() => _pos = v),
                              ),
                            ),
                          ),
                          Text(
                            _fmt(_total),
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 11,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          // تفاصيل الدرس وقائمة الدروس
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                Text(
                  lesson.title,
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 18,
                  ),
                ),
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.success.withValues(alpha: 0.10),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.shield_rounded,
                        color: AppColors.success,
                        size: 20,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          context.tr('protectedNote'),
                          style: const TextStyle(fontSize: 12),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 22),
                Text(
                  context.tr('lessonsList'),
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 16,
                    color: primary,
                  ),
                ),
                const SizedBox(height: 8),
                for (final l in chaptersFor(course.id).expand((c) => c.lessons))
                  LessonListTile(
                    course: course,
                    lesson: l,
                    current: l.id == lesson.id,
                    replace: true,
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  final String text;
  final IconData? icon;
  const _Pill({required this.text, this.icon});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.35),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, color: Colors.white, size: 12),
            const SizedBox(width: 4),
          ],
          Text(
            text,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 11,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}


/// مشغل فيديو حقيقي: رابط مؤقت (ساعتان) من المخزن الخاص
class _RealVideoPlayer extends ConsumerStatefulWidget {
  final Lesson lesson;
  const _RealVideoPlayer({required this.lesson});

  @override
  ConsumerState<_RealVideoPlayer> createState() => _RealVideoPlayerState();
}

class _RealVideoPlayerState extends ConsumerState<_RealVideoPlayer> {
  VideoPlayerController? _c;
  bool _loading = true;
  bool _error = false;

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    setState(() {
      _loading = true;
      _error = false;
    });
    final url = await ref.read(storageRepositoryProvider).signedLessonUrl(
          widget.lesson.filePath!,
          bucket: 'lesson-videos',
          seconds: 7200,
        );
    if (!mounted) return;
    if (url == null) {
      setState(() {
        _loading = false;
        _error = true;
      });
      return;
    }

    final controller = VideoPlayerController.networkUrl(Uri.parse(url));
    try {
      await controller.initialize();
    } catch (_) {
      await controller.dispose();
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = true;
      });
      return;
    }
    if (!mounted) {
      await controller.dispose();
      return;
    }
    controller.addListener(_onTick);
    setState(() {
      _c = controller;
      _loading = false;
    });
  }

  void _onTick() {
    if (mounted) setState(() {});
  }

  String _fmt(Duration d) {
    final m = d.inMinutes.toString().padLeft(2, '0');
    final s = (d.inSeconds % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  @override
  void dispose() {
    _c?.removeListener(_onTick);
    _c?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = _c;
    return AspectRatio(
      aspectRatio: 16 / 9,
      child: Container(
        color: Colors.black,
        child: _loading
            ? const Center(child: CircularProgressIndicator(color: Colors.white))
            : (_error || c == null)
                ? Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.error_outline_rounded,
                            color: Colors.white70, size: 36),
                        const SizedBox(height: 8),
                        Text(
                          context.tr('errGeneric'),
                          style: const TextStyle(color: Colors.white70),
                        ),
                        TextButton.icon(
                          onPressed: _init,
                          icon: const Icon(Icons.refresh_rounded),
                          label: Text(context.tr('videoRetry')),
                        ),
                      ],
                    ),
                  )
                : _player(c),
      ),
    );
  }

  Widget _player(VideoPlayerController c) {
    final total = c.value.duration;
    final pos = c.value.position;
    final totalMs = total.inMilliseconds <= 0 ? 1 : total.inMilliseconds;
    final posMs = pos.inMilliseconds.clamp(0, totalMs).toInt();

    return Stack(
      children: [
        Center(
          child: AspectRatio(
            aspectRatio: c.value.aspectRatio,
            child: VideoPlayer(c),
          ),
        ),
        // تشغيل / إيقاف
        Positioned.fill(
          child: GestureDetector(
            behavior: HitTestBehavior.translucent,
            onTap: () => c.value.isPlaying ? c.pause() : c.play(),
            child: Center(
              child: AnimatedOpacity(
                opacity: c.value.isPlaying ? 0 : 1,
                duration: const Duration(milliseconds: 200),
                child: Container(
                  width: 64,
                  height: 64,
                  decoration: const BoxDecoration(
                    color: AppColors.accent,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.play_arrow_rounded,
                    color: Colors.white,
                    size: 40,
                  ),
                ),
              ),
            ),
          ),
        ),
        // السرعة
        PositionedDirectional(
          top: 8,
          end: 8,
          child: PopupMenuButton<double>(
            tooltip: context.tr('speed'),
            onSelected: c.setPlaybackSpeed,
            itemBuilder: (_) => [
              for (final v in const [0.75, 1.0, 1.25, 1.5, 2.0])
                PopupMenuItem(value: v, child: Text('${v}x')),
            ],
            child: _Pill(text: '${c.value.playbackSpeed}x'),
          ),
        ),
        // شارة الحماية
        PositionedDirectional(
          top: 8,
          start: 8,
          child: _Pill(
            icon: Icons.shield_rounded,
            text: context.tr('protectedShort'),
          ),
        ),
        // شريط التقدم
        PositionedDirectional(
          start: 12,
          end: 12,
          bottom: 2,
          child: Directionality(
            textDirection: TextDirection.ltr,
            child: Row(
              children: [
                Text(
                  _fmt(pos),
                  style: const TextStyle(color: Colors.white, fontSize: 11),
                ),
                Expanded(
                  child: SliderTheme(
                    data: SliderTheme.of(context).copyWith(
                      trackHeight: 3,
                      thumbShape: const RoundSliderThumbShape(
                        enabledThumbRadius: 6,
                      ),
                      overlayShape: const RoundSliderOverlayShape(
                        overlayRadius: 12,
                      ),
                    ),
                    child: Slider(
                      value: posMs.toDouble(),
                      min: 0,
                      max: totalMs.toDouble(),
                      activeColor: AppColors.accent,
                      inactiveColor: Colors.white30,
                      onChanged: (v) =>
                          c.seekTo(Duration(milliseconds: v.toInt())),
                    ),
                  ),
                ),
                Text(
                  _fmt(total),
                  style: const TextStyle(color: Colors.white, fontSize: 11),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}