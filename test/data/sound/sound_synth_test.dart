import 'dart:math' as math;
import 'dart:typed_data';

import 'package:app_karate/data/sound/sound_synth.dart';
import 'package:flutter_test/flutter_test.dart';

/// −1 dBFS on a 16-bit scale.
final int _targetPeak = (32767 * math.pow(10, -1 / 20)).round();

int _peak(Iterable<int> samples) =>
    samples.fold(0, (peak, sample) => math.max(peak, sample.abs()));

int _samplesIn(Duration duration) =>
    soundSampleRate * duration.inMicroseconds ~/ Duration.microsecondsPerSecond;

/// Magnitude of [frequency] in [samples] (a single DFT bin).
double _magnitudeAt(List<int> samples, double frequency) {
  var real = 0.0;
  var imaginary = 0.0;
  for (var i = 0; i < samples.length; i++) {
    final angle = 2 * math.pi * frequency * i / soundSampleRate;
    real += samples[i] * math.cos(angle);
    imaginary -= samples[i] * math.sin(angle);
  }
  return math.sqrt(real * real + imaginary * imaginary);
}

/// Magnitudes of [samples] from 40 Hz to 4 kHz in 5 Hz steps.
Map<double, double> _spectrum(List<int> samples) => {
  for (var frequency = 40.0; frequency <= 4000; frequency += 5)
    frequency: _magnitudeAt(samples, frequency),
};

double _rms(List<int> samples) {
  var sum = 0.0;
  for (final sample in samples) {
    sum += sample * sample;
  }
  return math.sqrt(sum / samples.length);
}

void expectCleanEnvelope(Int16List pcm) {
  // Starts near zero: no click when the track starts.
  expect(pcm.first.abs(), lessThan(100));
  // Ends in silence: no click when the track stops.
  expect(pcm.last, 0);
  final tail = pcm.sublist(
    pcm.length - _samplesIn(const Duration(milliseconds: 50)),
  );
  expect(_peak(tail), lessThan(330), reason: 'last 50 ms below 1 % FS');
}

void main() {
  test('sample rate is 44 100 Hz', () {
    expect(soundSampleRate, 44100);
  });

  group('gong', () {
    final pcm = gongPcm();

    test('lasts between 2.5 and 3.5 s', () {
      expect(
        pcm.length,
        greaterThanOrEqualTo(_samplesIn(const Duration(milliseconds: 2500))),
      );
      expect(
        pcm.length,
        lessThanOrEqualTo(_samplesIn(const Duration(milliseconds: 3500))),
      );
    });

    test('peak normalised to about −1 dBFS without clipping', () {
      expect(_peak(pcm), inInclusiveRange(_targetPeak - 2, _targetPeak));
    });

    test('starts near zero and fades out to silence', () {
      expectCleanEnvelope(pcm);
    });

    // Phone speakers barely play below 300–400 Hz: the deep body must be
    // there, but the strike that carries to 2–3 m sits at 500–1500 Hz.
    group('spectrum of the first 300 ms', () {
      final spectrum = _spectrum(
        pcm.sublist(0, _samplesIn(const Duration(milliseconds: 300))),
      );
      final peak = spectrum.values.reduce(math.max);
      double strongestIn(double low, double high) => spectrum.entries
          .where((entry) => entry.key >= low && entry.key <= high)
          .map((entry) => entry.value)
          .reduce(math.max);
      double energyIn(double low, double high) => spectrum.entries
          .where((entry) => entry.key >= low && entry.key <= high)
          .fold(0, (sum, entry) => sum + entry.value * entry.value);

      test('has a strong deep component between 100 and 160 Hz', () {
        expect(strongestIn(100, 160), greaterThanOrEqualTo(0.25 * peak));
      });

      test('has a strike between 500 and 1500 Hz a phone can play', () {
        expect(strongestIn(500, 1500), greaterThanOrEqualTo(0.25 * peak));
        expect(
          energyIn(500, 1500),
          greaterThanOrEqualTo(0.2 * energyIn(40, 4000)),
        );
      });
    });

    test('is loud: RMS of the first second above 25 % of full scale', () {
      final firstSecond = pcm.sublist(0, soundSampleRate);
      expect(_rms(firstSecond), greaterThan(0.25 * 32767));
    });

    test('still rings after two seconds (long decay)', () {
      final at2s = _samplesIn(const Duration(seconds: 2));
      final window = pcm.sublist(at2s, at2s + 4410);
      expect(_peak(window), greaterThan(_targetPeak ~/ 50));
    });

    test('is deterministic and cached', () {
      expect(synthesizeGong(), orderedEquals(synthesizeGong()));
      expect(identical(gongPcm(), gongPcm()), isTrue);
    });
  });

  group('hyoshigi', () {
    final pcm = hyoshigiPcm();

    test('is a short clap: under 150 ms', () {
      expect(
        pcm.length,
        lessThan(_samplesIn(const Duration(milliseconds: 150))),
      );
      expect(
        pcm.length,
        greaterThanOrEqualTo(_samplesIn(const Duration(milliseconds: 80))),
      );
    });

    test('peak normalised to about −1 dBFS without clipping', () {
      expect(_peak(pcm), inInclusiveRange(_targetPeak - 2, _targetPeak));
    });

    test('starts near zero and fades out to silence', () {
      expectCleanEnvelope(pcm);
    });

    test('attack is sharp: the peak comes within the first 10 ms', () {
      final peak = _peak(pcm);
      final first10ms = pcm.sublist(
        0,
        _samplesIn(const Duration(milliseconds: 10)),
      );
      expect(_peak(first10ms), peak);
    });

    test('is a high wooden sound: dominant frequency 1.2 to 3.5 kHz', () {
      final window = pcm.sublist(
        0,
        _samplesIn(const Duration(milliseconds: 40)),
      );
      var bestFrequency = 0.0;
      var bestMagnitude = -1.0;
      for (var frequency = 100.0; frequency <= 6000; frequency += 25) {
        final magnitude = _magnitudeAt(window, frequency);
        if (magnitude > bestMagnitude) {
          bestMagnitude = magnitude;
          bestFrequency = frequency;
        }
      }
      expect(bestFrequency, inInclusiveRange(1200, 3500));
    });

    test('is deterministic and cached', () {
      expect(synthesizeHyoshigi(), orderedEquals(synthesizeHyoshigi()));
      expect(identical(hyoshigiPcm(), hyoshigiPcm()), isTrue);
    });
  });

  test('pcmToBytes writes 16-bit little-endian samples', () {
    final bytes = pcmToBytes(Int16List.fromList([1, -2, 0x1234]));

    expect(bytes, [0x01, 0x00, 0xFE, 0xFF, 0x34, 0x12]);
  });
}
