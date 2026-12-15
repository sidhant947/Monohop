import 'dart:math';
import 'dart:typed_data';

import 'package:audioplayers/audioplayers.dart';

abstract class SoundService {
  bool get isMuted;
  void setMuted(bool muted);
  Future<void> startAmbient();
  Future<void> setPaletteMood(int paletteIndex);
  Future<void> playLaunch(double powerRatio);
  Future<void> playLanding({required bool isPerfect, required int streak});
  Future<void> playMilestone();
  Future<void> playGameOver();
  void dispose();
}

class NoopSoundService implements SoundService {
  bool _muted = false;

  @override
  bool get isMuted => _muted;

  @override
  void setMuted(bool muted) {
    _muted = muted;
  }

  @override
  Future<void> startAmbient() async {}

  @override
  Future<void> setPaletteMood(int paletteIndex) async {}

  @override
  Future<void> playLaunch(double powerRatio) async {}

  @override
  Future<void> playLanding({
    required bool isPerfect,
    required int streak,
  }) async {}

  @override
  Future<void> playMilestone() async {}

  @override
  Future<void> playGameOver() async {}

  @override
  void dispose() {}
}

class ProceduralSoundService implements SoundService {
  ProceduralSoundService() {
    _initSounds();
  }

  static const int _sampleRate = 22050;
  static const List<double> _pentatonicFreqs = [
    523.25,
    587.33,
    659.25,
    783.99,
    880.00,
    1046.50,
    1174.66,
    1318.51,
  ];

  final AudioPlayer _ambientPlayer = AudioPlayer();
  final List<AudioPlayer> _sfxPool = List.generate(4, (_) => AudioPlayer());
  int _sfxIndex = 0;
  bool _muted = false;
  bool _ambientStarted = false;
  bool _disposed = false;
  int _currentMood = 0;

  late final List<Uint8List> _chimes;
  late final Uint8List _standardLanding;
  late final Uint8List _whoosh;
  late final Uint8List _milestone;
  late final Uint8List _gameOver;
  late final List<Uint8List> _ambientMoods;

  @override
  bool get isMuted => _muted;

  void _initSounds() {
    _configureAudioContext();
    _chimes = _pentatonicFreqs.map(_buildChimeWav).toList();
    _standardLanding = _buildSoftThudWav(196.0, 138.0, 0.24, 0.34);
    _whoosh = _buildWhooshWav();
    _milestone = _buildChordWav([523.25, 783.99, 1174.66], 1.1);
    _gameOver = _buildSoftThudWav(220.0, 130.0, 0.55, 0.28);
    _ambientMoods = [
      _buildAmbientWav(130.81, 196.00),
      _buildAmbientWav(146.83, 220.00),
      _buildAmbientWav(164.81, 246.94),
      _buildAmbientWav(174.61, 261.63),
      _buildAmbientWav(196.00, 293.66),
    ];
  }

  Future<void> _configureAudioContext() async {
    try {
      final context = AudioContext(
        android: const AudioContextAndroid(
          isSpeakerphoneOn: false,
          stayAwake: false,
          contentType: AndroidContentType.sonification,
          usageType: AndroidUsageType.game,
          audioFocus: AndroidAudioFocus.none,
        ),
        iOS: AudioContextIOS(
          category: AVAudioSessionCategory.ambient,
        ),
      );
      await AudioPlayer.global.setAudioContext(context);
      await _ambientPlayer.setAudioContext(context);
      for (final p in _sfxPool) {
        await p.setAudioContext(context);
      }
    } catch (_) {}
  }

  @override
  void setMuted(bool muted) {
    _muted = muted;
    try {
      if (_muted) {
        _ambientPlayer.setVolume(0.0);
      } else {
        _ambientPlayer.setVolume(0.16);
        if (!_ambientStarted) {
          startAmbient();
        }
      }
    } catch (_) {}
  }

  @override
  Future<void> startAmbient() async {
    if (_disposed || _muted || _ambientStarted) {
      return;
    }
    _ambientStarted = true;
    try {
      await _ambientPlayer.setReleaseMode(ReleaseMode.loop);
      await _ambientPlayer.setVolume(0.16);
      await _ambientPlayer.play(BytesSource(_ambientMoods[_currentMood]));
    } catch (_) {
      _ambientStarted = false;
    }
  }

  @override
  Future<void> setPaletteMood(int paletteIndex) async {
    final idx = paletteIndex.clamp(0, _ambientMoods.length - 1);
    if (idx == _currentMood) {
      return;
    }
    _currentMood = idx;
    if (_disposed || _muted || !_ambientStarted) {
      return;
    }
    try {
      await _ambientPlayer.play(BytesSource(_ambientMoods[_currentMood]));
    } catch (_) {}
  }

  Future<void> _playSfx(Uint8List bytes, double volume) async {
    if (_disposed || _muted) {
      return;
    }
    final player = _sfxPool[_sfxIndex];
    _sfxIndex = (_sfxIndex + 1) % _sfxPool.length;
    try {
      await player.setVolume(volume.clamp(0.0, 1.0));
      await player.play(BytesSource(bytes));
    } catch (_) {}
  }

  @override
  Future<void> playLaunch(double powerRatio) async {
    await _playSfx(_whoosh, 0.16 + 0.18 * powerRatio);
  }

  @override
  Future<void> playLanding({
    required bool isPerfect,
    required int streak,
  }) async {
    if (isPerfect) {
      final idx = (streak - 1).clamp(0, _chimes.length - 1);
      await _playSfx(_chimes[idx], 0.45);
    } else {
      await _playSfx(_standardLanding, 0.32);
    }
  }

  @override
  Future<void> playMilestone() async {
    await _playSfx(_milestone, 0.28);
  }

  @override
  Future<void> playGameOver() async {
    await _playSfx(_gameOver, 0.30);
  }

  @override
  void dispose() {
    _disposed = true;
    try {
      _ambientPlayer.dispose();
      for (final p in _sfxPool) {
        p.dispose();
      }
    } catch (_) {}
  }

  Uint8List _buildChimeWav(double freq) {
    const duration = 0.75;
    final totalSamples = (_sampleRate * duration).round();
    final samples = Int16List(totalSamples);
    for (int i = 0; i < totalSamples; i++) {
      final t = i / _sampleRate;
      final attack = (t / 0.012).clamp(0.0, 1.0);
      final decay = exp(-t * 4.8);
      final wave = sin(2 * pi * freq * t) * 0.78 +
          sin(2 * pi * freq * 2.0 * t) * 0.22 * exp(-t * 9.0);
      samples[i] = (wave * attack * decay * 14000).round().clamp(-32767, 32767);
    }
    return _encodeWav(samples);
  }

  Uint8List _buildSoftThudWav(
    double startFreq,
    double endFreq,
    double duration,
    double gain,
  ) {
    final totalSamples = (_sampleRate * duration).round();
    final samples = Int16List(totalSamples);
    double phase = 0.0;
    for (int i = 0; i < totalSamples; i++) {
      final t = i / _sampleRate;
      final progress = t / duration;
      final freq = startFreq + (endFreq - startFreq) * progress;
      phase += 2 * pi * freq / _sampleRate;
      final attack = (t / 0.008).clamp(0.0, 1.0);
      final decay = exp(-t * (6.0 / duration));
      final wave = sin(phase);
      samples[i] =
          (wave * attack * decay * gain * 26000).round().clamp(-32767, 32767);
    }
    return _encodeWav(samples);
  }

  Uint8List _buildWhooshWav() {
    const duration = 0.24;
    final totalSamples = (_sampleRate * duration).round();
    final samples = Int16List(totalSamples);
    final rng = Random(13);
    double lp = 0.0;
    for (int i = 0; i < totalSamples; i++) {
      final t = i / _sampleRate;
      final progress = t / duration;
      final env = sin(progress * pi);
      final noise = rng.nextDouble() * 2.0 - 1.0;
      lp = lp * 0.92 + noise * 0.08;
      samples[i] = (lp * env * 18000).round().clamp(-32767, 32767);
    }
    return _encodeWav(samples);
  }

  Uint8List _buildChordWav(List<double> freqs, double duration) {
    final totalSamples = (_sampleRate * duration).round();
    final samples = Int16List(totalSamples);
    for (int i = 0; i < totalSamples; i++) {
      final t = i / _sampleRate;
      final attack = (t / 0.14).clamp(0.0, 1.0);
      final decay = exp(-t * 2.4);
      double sum = 0.0;
      for (final f in freqs) {
        sum += sin(2 * pi * f * t);
      }
      sum /= freqs.length;
      samples[i] = (sum * attack * decay * 12000).round().clamp(-32767, 32767);
    }
    return _encodeWav(samples);
  }

  Uint8List _buildAmbientWav(double rootFreq, double fifthFreq) {
    const duration = 4.0;
    final totalSamples = (_sampleRate * duration).round();
    final samples = Int16List(totalSamples);
    final rng = Random(99);
    double lp = 0.0;
    for (int i = 0; i < totalSamples; i++) {
      final t = i / _sampleRate;
      final pad = sin(2 * pi * rootFreq * t) * 0.55 +
          sin(2 * pi * fifthFreq * t) * 0.35 +
          sin(2 * pi * rootFreq * 2.0 * t) * 0.10;
      final noise = rng.nextDouble() * 2.0 - 1.0;
      lp = lp * 0.985 + noise * 0.015;
      final swell = 0.78 + 0.22 * sin(2 * pi * (t / duration));
      final val = (pad * 0.32 + lp * 0.65) * swell * 9000;
      samples[i] = val.round().clamp(-32767, 32767);
    }
    return _encodeWav(samples);
  }

  Uint8List _encodeWav(Int16List samples) {
    final byteLength = samples.length * 2;
    final buffer = ByteData(44 + byteLength);
    buffer.setUint8(0, 0x52);
    buffer.setUint8(1, 0x49);
    buffer.setUint8(2, 0x46);
    buffer.setUint8(3, 0x46);
    buffer.setUint32(4, 36 + byteLength, Endian.little);
    buffer.setUint8(8, 0x57);
    buffer.setUint8(9, 0x41);
    buffer.setUint8(10, 0x56);
    buffer.setUint8(11, 0x45);
    buffer.setUint8(12, 0x66);
    buffer.setUint8(13, 0x6D);
    buffer.setUint8(14, 0x74);
    buffer.setUint8(15, 0x20);
    buffer.setUint32(16, 16, Endian.little);
    buffer.setUint16(20, 1, Endian.little);
    buffer.setUint16(22, 1, Endian.little);
    buffer.setUint32(24, _sampleRate, Endian.little);
    buffer.setUint32(28, _sampleRate * 2, Endian.little);
    buffer.setUint16(32, 2, Endian.little);
    buffer.setUint16(34, 16, Endian.little);
    buffer.setUint8(36, 0x64);
    buffer.setUint8(37, 0x61);
    buffer.setUint8(38, 0x74);
    buffer.setUint8(39, 0x61);
    buffer.setUint32(40, byteLength, Endian.little);
    for (int i = 0; i < samples.length; i++) {
      buffer.setInt16(44 + i * 2, samples[i], Endian.little);
    }
    return buffer.buffer.asUint8List();
  }
}
