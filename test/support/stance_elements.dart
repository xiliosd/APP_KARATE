import 'package:app_karate/domain/pose/pose_frame.dart';
import 'package:app_karate/domain/program/body_point.dart';
import 'package:app_karate/domain/program/criterion.dart';
import 'package:app_karate/domain/program/element.dart';
import 'package:app_karate/domain/program/localized_text.dart';
import 'package:app_karate/domain/program/metric.dart';

import 'synthetic_pose.dart';

Criterion kneeCriterion(String id, BodySide side, double target) {
  return Criterion(
    id: id,
    metric: JointAngleMetric(
      BodyPoint(side, BodyJoint.hip),
      BodyPoint(side, BodyJoint.knee),
      BodyPoint(side, BodyJoint.ankle),
    ),
    target: target,
    tolerance: 10,
    weight: 1,
    label: LocalizedText({'es': 'Rodilla $id', 'en': 'Knee $id'}),
    correctionWhenLow: const LocalizedText({
      'es': 'Abre la rodilla',
      'en': 'Open the knee',
    }),
    correctionWhenHigh: const LocalizedText({
      'es': 'Dobla la rodilla',
      'en': 'Bend the knee',
    }),
  );
}

KarateElement buildStanceElement(
  String id,
  String japaneseName,
  CameraView view,
  List<Criterion> criteria,
) {
  return KarateElement(
    id: id,
    kind: ElementKind.dachi,
    japaneseName: japaneseName,
    name: LocalizedText({'es': 'Posición $id', 'en': 'Stance $id'}),
    description: const LocalizedText({'es': 'Descripción'}),
    cameraView: view,
    evaluation: EvaluationMode.criteria,
    criteria: criteria,
    notChecked: const [
      LocalizedText({'es': 'Peso', 'en': 'Weight'}),
    ],
    components: const [],
    sources: const [],
  );
}

final KarateElement zenkutsuElement = buildStanceElement(
  'zenkutsu-dachi',
  'Zenkutsu-dachi',
  CameraView.side,
  [
    kneeCriterion('front-knee', BodySide.front, 120),
    kneeCriterion('back-knee', BodySide.back, 175),
  ],
);

final KarateElement kokutsuElement = buildStanceElement(
  'kokutsu-dachi',
  'Kokutsu-dachi',
  CameraView.side,
  [kneeCriterion('front-knee', BodySide.front, 120)],
);

final KarateElement kibaElement = buildStanceElement(
  'kiba-dachi',
  'Kiba-dachi',
  CameraView.front,
  [kneeCriterion('knees', BodySide.each, 130)],
);

PoseFrame sideFrame(int timestampMs, {double frontKnee = 120}) {
  return buildSideStance(
    frontKneeAngle: frontKnee,
    backKneeAngle: 175,
    stanceLengthInShoulderWidths: 2,
    timestampMs: timestampMs,
  );
}

PoseFrame frontFrame(int timestampMs) {
  return buildFrontStance(
    feetWidthInShoulderWidths: 2,
    kneeAngle: 130,
    timestampMs: timestampMs,
  );
}
