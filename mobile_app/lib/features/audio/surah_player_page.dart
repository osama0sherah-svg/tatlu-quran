import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart';
import 'package:just_audio_background/just_audio_background.dart';

import '../../core/audio/reciter_catalog.dart';
import '../reciters/reciters_page.dart';

/// يشغّل سورة كاملة بالقارئ المختار. الصوت يُبث من الإنترنت، ولا يُحفظ داخل التطبيق بعد.
class SurahPlayerPage extends StatefulWidget {
  const SurahPlayerPage({
    super.key,
    required this.surah,
    required this.surahName,
  });

  final int surah;
  final String surahName;

  @override
  State<SurahPlayerPage> createState() => _SurahPlayerPageState();
}

class _SurahPlayerPageState extends State<SurahPlayerPage> {
  final AudioPlayer _player = AudioPlayer();
  Reciter? _reciter;
  String? _error;

  @override
  void initState() {
    super.initState();
    _initialize();
  }

  @override
  void dispose() {
    _player.dispose();
    super.dispose();
  }

  Future<void> _initialize() async {
    await ReciterCatalog.restoreSelected();
    if (!mounted) return;
    setState(() => _reciter = ReciterCatalog.selected.value);
    if (_reciter != null) await _start();
  }

  Future<void> _start() async {
    final reciter = _reciter;
    if (reciter == null) return;

    setState(() => _error = null);
    try {
      await _player.setAudioSource(
        AudioSource.uri(
          Uri.parse(reciter.surahUrl(widget.surah)),
          tag: MediaItem(
            id: '${reciter.id}-${widget.surah}',
            album: 'تَتْلُو | القرآن الكريم',
            title: widget.surahName,
            artist: reciter.name,
          ),
        ),
      );
      if (!mounted) return;
      _player.play();
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'تعذّر تشغيل التلاوة. تأكد من اتصال الإنترنت وحاول مرة أخرى.';
      });
    }
  }

  Future<void> _pickReciter() async {
    final picked = await Navigator.push<Reciter>(
      context,
      MaterialPageRoute(builder: (_) => RecitersPage(surah: widget.surah)),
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

  Future<void> _togglePlay(PlayerState state) async {
    if (state.playing) {
      await _player.pause();
      return;
    }
    if (state.processingState == ProcessingState.completed) {
      await _player.seek(Duration.zero);
    }
    _player.play();
  }

  String _formatDuration(Duration? duration) {
    if (duration == null) return '--:--';
    final minutes = duration.inMinutes.remainder(60).toString().padLeft(2, '0');
    final seconds = duration.inSeconds.remainder(60).toString().padLeft(2, '0');
    final hours = duration.inHours;
    return hours > 0
        ? '$hours:$minutes:$seconds'
        : '$minutes:$seconds';
  }

  Widget _buildControls() {
    return Column(
      children: [
        StreamBuilder<Duration?>(
          stream: _player.durationStream,
          builder: (context, durationSnapshot) {
            final duration = durationSnapshot.data;
            final maxMs = (duration?.inMilliseconds ?? 0).toDouble();
            return StreamBuilder<Duration>(
              stream: _player.positionStream,
              builder: (context, positionSnapshot) {
                final positionMs = (positionSnapshot.data?.inMilliseconds ?? 0)
                    .toDouble();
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
                          Text(_formatDuration(positionSnapshot.data)),
                          Text(_formatDuration(duration)),
                        ],
                      ),
                    ),
                  ],
                );
              },
            );
          },
        ),
        const SizedBox(height: 12),
        StreamBuilder<PlayerState>(
          stream: _player.playerStateStream,
          builder: (context, snapshot) {
            final state = snapshot.data;
            final processing = state?.processingState;

            if (processing == ProcessingState.loading ||
                processing == ProcessingState.buffering) {
              return const SizedBox(
                width: 56,
                height: 56,
                child: CircularProgressIndicator(),
              );
            }

            final playing = state?.playing ?? false;
            return IconButton.filled(
              iconSize: 48,
              tooltip: playing ? 'إيقاف مؤقت' : 'تشغيل',
              icon: Icon(playing ? Icons.pause : Icons.play_arrow),
              onPressed: state == null ? null : () => _togglePlay(state),
            );
          },
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final reciter = _reciter;

    return Scaffold(
      appBar: AppBar(title: Text(widget.surahName)),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                reciter?.name ?? 'لم تختر قارئًا بعد',
                style: Theme.of(context).textTheme.titleLarge,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),
              if (_error != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 16),
                  child: Text(_error!, textAlign: TextAlign.center),
                ),
              if (reciter == null)
                FilledButton(
                  onPressed: _pickReciter,
                  child: const Text('اختر القارئ'),
                )
              else ...[
                _buildControls(),
                const SizedBox(height: 16),
                TextButton(
                  onPressed: _pickReciter,
                  child: const Text('تغيير القارئ'),
                ),
              ],
              const SizedBox(height: 24),
              const Text(
                'مصدر بيانات القراء والتلاوات: MP3Quran.net',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 12),
              ),
              const SizedBox(height: 4),
              const Text(
                'يتطلب تشغيل التلاوة اتصالًا بالإنترنت.',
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
