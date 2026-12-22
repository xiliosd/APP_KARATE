import 'dart:math' as math;
import 'dart:typed_data';

/// Sample rate of every synthesised sound (16-bit mono PCM).
const int soundSampleRate = 44100;

/// Peak level of every sound: −1 dBFS, loud enough for 2–3 m without
/// clipping on the phone's speaker.
const double _peakLevel = 0.8912509381;

/// Fixed seed: the same bytes on every launch, so tests can pin them.
const int _noiseSeed = 7;

/// The end-of-hold gong; synthesised on first use and kept.
Int16List gongPcm() => _gong ??= synthesizeGong().asUnmodifiableView();

/// The countdown's wooden clap; synthesised on first use and kept.
Int16List hyoshigiPcm() =>
    _hyoshigi ??= synthesizeHyoshigi().asUnmodifiableView();

Int16List? _gong;
Int16List? _hyoshigi;

/// A deep temple gong, like the one that ends a round in the dojo: an
/// inharmonic stack of partials over a 120 Hz fundamental, each with a
/// slightly detuned twin so it beats, a noisy mallet strike and a long decay
/// in which the high partials die first.
///
/// A phone speaker barely plays below 300–400 Hz, so the 120 Hz body is
/// mostly felt as the "gong" character; what is heard at 2–3 m is the strike
/// partials at 500–1500 Hz and the mallet. A gentle soft clip then raises the
/// loudness without clipping.
Int16List synthesizeGong() {
  const fundamental = 120.0;
  const duration = 3.0;
  // Ratios of a large flat gong (inharmonic, unlike a bell's).
  // The last four (≈ 560–1340 Hz) are the strike partials.
  const ratios = [1.0, 1.48, 2.16, 2.75, 3.4, 4.7, 6.3, 8.6, 11.2];
  const amplitudes = [1.0, 0.55, 0.38, 0.25, 0.16, 0.8, 0.7, 0.5, 0.35];
  // Seconds for each partial to fall to 1/e.
  const decays = [1.2, 0.85, 0.6, 0.42, 0.3, 0.5, 0.38, 0.28, 0.2];
  const twinAmplitude = 0.35;
  const malletDuration = 0.03;
  const malletDecay = 0.006;
  const malletAmplitude = 0.6;
  const fadeOut = 0.4;
  const softClipDrive = 2.5;

  final length = (duration * soundSampleRate).round();
  final samples = Float64List(length);
  final random = math.Random(_noiseSeed);
  var malletNoise = 0.0;
  for (var i = 0; i < length; i++) {
    final time = i / soundSampleRate;
    var value = 0.0;
    for (var k = 0; k < ratios.length; k++) {
      final frequency = fundamental * ratios[k];
      // A beat of about 0.6–3 Hz, faster for higher partials.
      final twinFrequency = frequency + 0.6 * (k + 1);
      final envelope = amplitudes[k] * math.exp(-time / decays[k]);
      value +=
          envelope *
          (math.sin(2 * math.pi * frequency * time) +
              twinAmplitude * math.sin(2 * math.pi * twinFrequency * time));
    }
    if (time < malletDuration) {
      // One-pole low-pass (≈ 5 kHz): a felt mallet, not a hiss.
      malletNoise += 0.5 * ((random.nextDouble() * 2 - 1) - malletNoise);
      value += malletAmplitude * math.exp(-time / malletDecay) * malletNoise;
    }
    samples[i] = value;
  }
  _rampIn(samples, const Duration(milliseconds: 2));
  _fadeOut(samples, fadeOut);
  _softClip(samples, softClipDrive);
  return _normalise(samples);
}

/// Hyoshigi, the two wooden blocks struck together: a dry clap of band-
/// limited noise and two short high resonances of the wood.
Int16List synthesizeHyoshigi() {
  const duration = 0.1;
  const resonances = [1850.0, 2650.0];
  const resonanceAmplitudes = [1.0, 0.7];
  const resonanceDecays = [0.01, 0.006];
  const noiseDecay = 0.004;
  const noiseAmplitude = 0.8;
  const fadeOut = 0.05;

  final length = (duration * soundSampleRate).round();
  final samples = Float64List(length);
  final random = math.Random(_noiseSeed);
  // Band-pass of about 0.8–4 kHz: the difference of two one-pole low-passes.
  final highCut = _onePoleCoefficient(4000);
  final lowCut = _onePoleCoefficient(800);
  var highPassed = 0.0;
  var lowPassed = 0.0;
  for (var i = 0; i < length; i++) {
    final time = i / soundSampleRate;
    var value = 0.0;
    for (var k = 0; k < resonances.length; k++) {
      value +=
          resonanceAmplitudes[k] *
          math.exp(-time / resonanceDecays[k]) *
          math.sin(2 * math.pi * resonances[k] * time);
    }
    final noise = random.nextDouble() * 2 - 1;
    highPassed += highCut * (noise - highPassed);
    lowPassed += lowCut * (noise - lowPassed);
    value +=
        noiseAmplitude *
        math.exp(-time / noiseDecay) *
        (highPassed - lowPassed);
    samples[i] = value;
  }
  _rampIn(samples, const Duration(microseconds: 500));
  _fadeOut(samples, fadeOut);
  return _normalise(samples);
}

/// Little-endian 16-bit bytes, the layout Android's AudioTrack expects.
Uint8List pcmToBytes(Int16List pcm) {
  final bytes = ByteData(pcm.length * 2);
  for (var i = 0; i < pcm.length; i++) {
    bytes.setInt16(i * 2, pcm[i], Endian.little);
  }
  return bytes.buffer.asUint8List();
}

double _onePoleCoefficient(double cutoff) =>
    1 - math.exp(-2 * math.pi * cutoff / soundSampleRate);

/// A linear rise from zero, so the speaker does not click at the start.
void _rampIn(Float64List samples, Duration duration) {
  final length = math.min(
    samples.length,
    soundSampleRate * duration.inMicroseconds ~/ Duration.microsecondsPerSecond,
  );
  for (var i = 0; i < length; i++) {
    samples[i] *= i / length;
  }
}

/// A raised-cosine fall to exactly zero over the last [seconds].
void _fadeOut(Float64List samples, double seconds) {
  final length = math.min(samples.length, (seconds * soundSampleRate).round());
  final start = samples.length - length;
  for (var i = 0; i < length; i++) {
    final progress = (i + 1) / length;
    samples[start + i] *= 0.5 * (1 + math.cos(math.pi * progress));
  }
}

/// A tanh curve over the signal scaled to ±1: quiet parts are raised about
/// [drive] times, peaks are rounded instead of clipped; zero stays zero, so
/// the faded tail still ends in silence.
void _softClip(Float64List samples, double drive) {
  var peak = 0.0;
  for (final sample in samples) {
    peak = math.max(peak, sample.abs());
  }
  if (peak == 0) {
    return;
  }
  for (var i = 0; i < samples.length; i++) {
    samples[i] = _tanh(drive * samples[i] / peak);
  }
}

double _tanh(double x) {
  final e = math.exp(2 * x);
  return (e - 1) / (e + 1);
}

Int16List _normalise(Float64List samples) {
  var peak = 0.0;
  for (final sample in samples) {
    peak = math.max(peak, sample.abs());
  }
  final target = 32767 * _peakLevel;
  final scale = peak == 0 ? 0.0 : target / peak;
  final pcm = Int16List(samples.length);
  for (var i = 0; i < samples.length; i++) {
    pcm[i] = (samples[i] * scale).round().clamp(-32767, 32767);
  }
  return pcm;
}
