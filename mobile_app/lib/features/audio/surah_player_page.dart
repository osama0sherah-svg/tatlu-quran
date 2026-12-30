import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart';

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
    _reciter = ReciterCatalog.selected.value;
    if (_reciter != null) _start();
  }

  @override
  void dispose() {
    _player.dispose();
    super.dispose();
  }

  Future<void> _start() async {
    final reciter = _reciter;
    if (reciter == null) return;

    _error = null;
    try {
      await _player.setUrl(reciter.surahUrl(widget.surah));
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
    if (picked == null) return;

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

  Widget _buildControls() {
    return StreamBuilder<PlayerState>(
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
    );
  }

  @override
  Widget build(BuildContext context) {
    final reciter = _reciter;

    return Scaffold(
      appBar: AppBar(title: Text(widget.surahName)),
      body: Center(
        child: Padding(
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
            ],
          ),
        ),
      ),
    );
  }
}
