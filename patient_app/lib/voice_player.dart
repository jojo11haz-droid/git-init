import 'dart:async';
import 'dart:typed_data';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';

import 'theme.dart';
import 'voice_source.dart';

/// What the clip is, from its first bytes (the download carries no type).
({String mime, String ext}) sniffAudio(Uint8List b) {
  bool at(int i, List<int> sig) {
    if (b.length < i + sig.length) return false;
    for (var k = 0; k < sig.length; k++) {
      if (b[i + k] != sig[k]) return false;
    }
    return true;
  }

  if (at(0, const [0x1A, 0x45, 0xDF, 0xA3])) return (mime: 'audio/webm', ext: 'webm');
  if (at(4, 'ftyp'.codeUnits)) return (mime: 'audio/mp4', ext: 'm4a');
  if (at(0, 'RIFF'.codeUnits)) return (mime: 'audio/wav', ext: 'wav');
  if (at(0, 'OggS'.codeUnits)) return (mime: 'audio/ogg', ext: 'ogg');
  if (at(0, 'ID3'.codeUnits) || at(0, const [0xFF, 0xFB])) return (mime: 'audio/mpeg', ext: 'mp3');
  return (mime: 'audio/mp4', ext: 'm4a');
}

/// Play / pause a check-in's voice memo. The clip is downloaded on the first
/// tap (with the signed-in session), then played from memory or a temp file.
class VoiceMemoPlayer extends StatefulWidget {
  const VoiceMemoPlayer({
    super.key,
    required this.load,
    required this.playLabel,
    required this.pauseLabel,
    required this.cantPlay,
  });

  final Future<Uint8List> Function() load;
  final String playLabel, pauseLabel;

  /// Shown when this device can't play the clip (e.g. a browser recording
  /// opened on an iPhone).
  final String cantPlay;

  @override
  State<VoiceMemoPlayer> createState() => _VoiceMemoPlayerState();
}

class _VoiceMemoPlayerState extends State<VoiceMemoPlayer> {
  AudioPlayer? _player;
  final _subs = <StreamSubscription<Object?>>[];
  bool _loading = false, _playing = false, _ready = false;
  String? _error;
  Duration _pos = Duration.zero, _dur = Duration.zero;

  @override
  void dispose() {
    for (final s in _subs) {
      s.cancel();
    }
    _player?.dispose();
    super.dispose();
  }

  Future<void> _toggle() async {
    if (_loading) return;
    final p = _player;
    if (_ready && p != null) {
      if (_playing) {
        await p.pause();
      } else {
        await p.resume();
      }
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final bytes = await widget.load();
      final kind = sniffAudio(bytes);
      final src = await voiceSource(bytes, kind.mime, kind.ext);
      final player = AudioPlayer();
      _subs.addAll([
        player.onPlayerStateChanged.listen((st) {
          if (mounted) setState(() => _playing = st == PlayerState.playing);
        }),
        player.onPositionChanged.listen((d) {
          if (mounted) setState(() => _pos = d);
        }),
        player.onDurationChanged.listen((d) {
          if (mounted) setState(() => _dur = d);
        }),
        player.onPlayerComplete.listen((_) {
          if (mounted) setState(() => _pos = Duration.zero);
        }),
      ]);
      _player = player;
      await player.setReleaseMode(ReleaseMode.stop);
      await player.play(src);
      if (mounted) setState(() => _ready = true);
    } catch (_) {
      if (mounted) setState(() => _error = widget.cantPlay);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  String _fmt(Duration d) => '${d.inMinutes}:${(d.inSeconds % 60).toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        TextButton.icon(
          onPressed: _loading ? null : _toggle,
          icon: _loading
              ? const SizedBox(
                  width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: BtwColors.moss))
              : Icon(_playing ? Icons.pause_circle_outline_rounded : Icons.play_circle_outline_rounded,
                  size: 20, color: BtwColors.moss),
          label: Text(_playing ? widget.pauseLabel : widget.playLabel,
              style: const TextStyle(color: BtwColors.moss)),
        ),
        if (_ready && _dur > Duration.zero)
          Text('${_fmt(_pos)} / ${_fmt(_dur)}',
              style: const TextStyle(fontSize: 12, color: BtwColors.inkSoft)),
      ]),
      if (_error != null)
        Padding(
          padding: const EdgeInsets.only(left: 8, bottom: 4),
          child: Text(_error!, style: const TextStyle(fontSize: 12, color: BtwColors.clay)),
        ),
    ]);
  }
}
