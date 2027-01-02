import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:just_audio/just_audio.dart';
import 'package:just_audio_background/just_audio_background.dart';

import '../../core/audio/audio_download_store.dart';
import '../../core/audio/audio_error_message.dart';
import '../../core/audio/reciter_catalog.dart';
import '../../core/quran/quran_repository.dart';
import '../reciters/reciters_page.dart';
import 'audio_downloads_page.dart';

/// مشغل تلاوات السور مع دعم التحكم بالخلفية عبر إشعار النظام.
class SurahPlayerPage extends StatefulWidget {
  const SurahPlayerPage({
    super.key,
    required this.surah,
    required this.surahName,
    this.initialReciter,
  });

  final int surah;
  final String surahName;
  /// قارئ مؤقت عند فتح ملف محلي لا تتوفر بياناته في الدليل الحالي.
  final Reciter? initialReciter;

  @override
  State<SurahPlayerPage> createState() => _SurahPlayerPageState();
}

class _SurahPlayerPageState extends State<SurahPlayerPage> {
  static final RegExp _surahTag = RegExp(
    r'<sura index="(\d+)" ayas="\d+" start="\d+" name="([^"]+)"',
  );

  final AudioPlayer _player = AudioPlayer();
  StreamSubscription<dynamic>? _playerErrorSubscription;
  Reciter? _reciter;
  late int _surah;
  late String _surahName;
  String? _error;
  bool _repeatOne = false;
  bool _downloading = false;

  @override
  void initState() {
    super.initState();
    _surah = widget.surah;
    _surahName = widget.surahName;
    _playerErrorSubscription = _player.playbackEventStream.listen(
      (_) {},
      onError: (Object error, StackTrace stackTrace) {
        if (!mounted) return;
        setState(() => _error = audioPlaybackErrorMessage(error));
      },
    );
    _initialize();
  }

  @override
  void dispose() {
    _playerErrorSubscription?.cancel();
    _player.dispose();
    super.dispose();
  }

  Future<void> _initialize() async {
    try {
      final initial = widget.initialReciter;
      if (initial != null) {
        if (!mounted) return;
        setState(() => _reciter = initial);
        await _start();
        return;
      }
      await ReciterCatalog.restoreSelected();
      if (!mounted) return;
      final selected = ReciterCatalog.selected.value;
      if (selected == null) {
        setState(() => _error = 'اختر قارئًا لبدء التلاوة.');
        return;
      }
      if (!selected.hasSurah(_surah)) {
        setState(() => _error = 'هذه السورة غير متاحة للقارئ المختار.');
        return;
      }
      setState(() => _reciter = selected);
      await _start();
    } catch (_) {
      if (!mounted) return;
      setState(() => _error = 'تعذر تهيئة مشغل التلاوة. حاول مرة أخرى.');
    }
  }

  Future<void> _start() async {
    final reciter = _reciter;
    if (reciter == null) return;

    setState(() => _error = null);
    try {
      final mediaItem = MediaItem(
        id: '${reciter.id}-$_surah',
        album: 'تَتْلُو | القرآن الكريم',
        title: _surahName,
        artist: reciter.name,
      );
      final localFile = await AudioDownloadStore.fileFor(reciter.id, _surah);
      if (widget.initialReciter != null && localFile == null) {
        if (!mounted) return;
        setState(() {
          _error = 'ملف التلاوة المحمّل غير موجود. حدّث قائمة التنزيلات ثم حاول مرة أخرى.';
        });
        return;
      }
      await _player.setAudioSource(
        localFile != null
            ? AudioSource.file(localFile.path, tag: mediaItem)
            : AudioSource.uri(
                Uri.parse(reciter.surahUrl(_surah)),
                tag: mediaItem,
              ),
      );
      if (!mounted) return;
      unawaited(_player.play().catchError((Object error) {
        if (!mounted) return;
        setState(() => _error = audioPlaybackErrorMessage(error));
      }));
    } catch (error) {
      if (!mounted) return;
      setState(() => _error = audioPlaybackErrorMessage(error));
    }
  }

  Future<void> _pickReciter() async {
    final picked = await Navigator.push<Reciter>(
      context,
      MaterialPageRoute(builder: (_) => RecitersPage(surah: _surah)),
    );
    if (picked == null || !mounted) return;

    await ReciterCatalog.setSelected(picked);
    if (!mounted) return;
    setState(() {
      _reciter = picked;
      _error = null;
    });
    await _start();
  }

  Future<void> _downloadCurrentSurah() async {
    final reciter = _reciter;
    if (reciter == null || _downloading) return;
    setState(() => _downloading = true);
    try {
      await AudioDownloadStore.download(
        reciter: reciter,
        surah: _surah,
        surahName: _surahName,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('تم تنزيل سورة $_surahName للاستماع دون إنترنت.')),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('تعذر تنزيل التلاوة. تحقق من الاتصال والمساحة المتاحة.')),
      );
    } finally {
      if (mounted) setState(() => _downloading = false);
    }
  }

  void _openDownloads() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const AudioDownloadsPage()),
    );
  }

  Future<void> _togglePlay(PlayerState state) async {
    try {
      if (state.playing) {
        await _player.pause();
        return;
      }
      if (state.processingState == ProcessingState.completed) {
        await _player.seek(Duration.zero);
      }
      unawaited(_player.play().catchError((Object error) {
        if (!mounted) return;
        setState(() => _error = audioPlaybackErrorMessage(error));
      }));
    } catch (error) {
      if (!mounted) return;
      setState(() => _error = audioPlaybackErrorMessage(error));
    }
  }

  Future<void> _changeSurah(int delta) async {
    final reciter = _reciter;
    final target = _surah + delta;
    if (reciter == null || target < 1 || target > 114 ||
        !reciter.hasSurah(target)) {
      return;
    }

    try {
      final xml = await rootBundle.loadString(QuranRepository.metadataAssetPath);
      String? name;
      for (final match in _surahTag.allMatches(xml)) {
        if (int.parse(match.group(1)!) == target) {
          name = match.group(2);
          break;
        }
      }
      if (!mounted) return;
      setState(() {
        _surah = target;
        _surahName = name ?? 'سورة $target';
      });
      await _start();
    } catch (_) {
      if (!mounted) return;
      setState(() => _error = 'تعذر الانتقال إلى السورة المطلوبة.');
    }
  }

  Future<void> _toggleRepeat() async {
    final next = !_repeatOne;
    await _player.setLoopMode(next ? LoopMode.one : LoopMode.off);
    if (!mounted) return;
    setState(() => _repeatOne = next);
  }

  String _formatDuration(Duration? duration) {
    if (duration == null) return '--:--';
    final minutes = duration.inMinutes.remainder(60).toString().padLeft(2, '0');
    final seconds = duration.inSeconds.remainder(60).toString().padLeft(2, '0');
    final hours = duration.inHours;
    return hours > 0 ? '$hours:$minutes:$seconds' : '$minutes:$seconds';
  }

  Widget _buildProgress() {
    return StreamBuilder<Duration?>(
      stream: _player.durationStream,
      builder: (context, durationSnapshot) {
        final duration = durationSnapshot.data;
        final maxMs = (duration?.inMilliseconds ?? 0).toDouble();
        return StreamBuilder<Duration>(
          stream: _player.positionStream,
          builder: (context, positionSnapshot) {
            final position = positionSnapshot.data ?? Duration.zero;
            final positionMs = position.inMilliseconds.toDouble();
            final sliderMax = maxMs > 0 ? maxMs : 1.0;
            final sliderValue = positionMs.clamp(0.0, sliderMax);
            return Column(
              children: [
                Slider(
                  min: 0,
                  max: sliderMax,
                  value: sliderValue,
                  onChanged: maxMs <= 0
                      ? null
                      : (value) => _player.seek(
                            Duration(milliseconds: value.round()),
                          ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(_formatDuration(position)),
                      Text(_formatDuration(duration)),
                    ],
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Widget _buildTransport() {
    final reciter = _reciter;
    final canPrevious = reciter != null && _surah > 1 &&
        reciter.hasSurah(_surah - 1);
    final canNext = reciter != null && _surah < 114 &&
        reciter.hasSurah(_surah + 1);

    return StreamBuilder<PlayerState>(
      stream: _player.playerStateStream,
      builder: (context, snapshot) {
        final state = snapshot.data;
        final processing = state?.processingState;
        final busy = processing == ProcessingState.loading ||
            processing == ProcessingState.buffering;
        return Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            IconButton(
              tooltip: 'السورة السابقة',
              onPressed: canPrevious ? () => _changeSurah(-1) : null,
              icon: const Icon(Icons.skip_previous_rounded),
              iconSize: 34,
            ),
            const SizedBox(width: 16),
            if (busy)
              const SizedBox(
                width: 58,
                height: 58,
                child: CircularProgressIndicator(),
              )
            else
              IconButton.filled(
                iconSize: 48,
                tooltip: state?.playing == true ? 'إيقاف مؤقت' : 'تشغيل',
                icon: Icon(
                  state?.playing == true ? Icons.pause : Icons.play_arrow,
                ),
                onPressed: state == null ? null : () => _togglePlay(state),
              ),
            const SizedBox(width: 16),
            IconButton(
              tooltip: 'السورة التالية',
              onPressed: canNext ? () => _changeSurah(1) : null,
              icon: const Icon(Icons.skip_next_rounded),
              iconSize: 34,
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final reciter = _reciter;
    return Scaffold(
      appBar: AppBar(title: Text(_surahName)),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.menu_book_rounded, size: 76),
              const SizedBox(height: 18),
              Text(
                _surahName,
                style: Theme.of(context).textTheme.headlineSmall,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                reciter?.name ?? 'جارٍ تحميل بيانات القارئ',
                style: Theme.of(context).textTheme.titleMedium,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 28),
              if (_error != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Text(_error!, textAlign: TextAlign.center),
                ),
              _buildProgress(),
              const SizedBox(height: 16),
              _buildTransport(),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  IconButton(
                    tooltip: _repeatOne ? 'إلغاء تكرار السورة' : 'تكرار السورة',
                    onPressed: _toggleRepeat,
                    color: _repeatOne
                        ? Theme.of(context).colorScheme.primary
                        : null,
                    icon: const Icon(Icons.repeat_one_rounded),
                  ),
                  IconButton(
                    tooltip: 'تنزيل السورة للاستماع دون إنترنت',
                    onPressed: _downloading ? null : _downloadCurrentSurah,
                    icon: _downloading
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.download_for_offline_outlined),
                  ),
                  IconButton(
                    tooltip: 'التلاوات المحمّلة',
                    onPressed: _openDownloads,
                    icon: const Icon(Icons.folder_open_outlined),
                  ),
                  TextButton(
                    onPressed: _pickReciter,
                    child: const Text('تغيير القارئ'),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              const Text(
                'مصدر بيانات القراء والتلاوات: MP3Quran.net',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 12),
              ),
              const SizedBox(height: 4),
              const Text(
                'يمكن تشغيل السور المحمّلة دون إنترنت.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 12),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
