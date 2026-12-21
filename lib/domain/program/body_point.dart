import 'json_reader.dart';

/// Which body side a point belongs to. `front`/`back` are the leading and
/// trailing leg (or arm) of the stance; `each` means both sides.
enum BodySide { front, back, left, right, mid, each }

enum BodyJoint {
  nose,
  shoulder,
  elbow,
  wrist,
  hip,
  knee,
  ankle,
  heel,
  footIndex,
}

/// A body point such as `front.knee`, `mid.hip` or `nose`.
class BodyPoint {
  const BodyPoint(this.side, this.joint);

  /// Parses `side.joint`; a bare `nose` means side `mid`.
  static BodyPoint parse(String text, {String path = ''}) {
    final where = path.isEmpty ? '' : '$path: ';
    final parts = text.split('.');
    if (text == 'nose') {
      return const BodyPoint(BodySide.mid, BodyJoint.nose);
    }
    if (parts.length != 2) {
      throw ProgramFormatException('${where}invalid body point "$text"');
    }
    final side = BodySide.values.where((value) => value.name == parts[0]);
    final joint = BodyJoint.values.where((value) => value.name == parts[1]);
    if (side.isEmpty) {
      throw ProgramFormatException('${where}unknown side in "$text"');
    }
    if (joint.isEmpty) {
      throw ProgramFormatException('${where}unknown joint in "$text"');
    }
    return BodyPoint(side.first, joint.first);
  }

  final BodySide side;
  final BodyJoint joint;

  @override
  bool operator ==(Object other) {
    return other is BodyPoint && other.side == side && other.joint == joint;
  }

  @override
  int get hashCode => Object.hash(side, joint);

  @override
  String toString() => '${side.name}.${joint.name}';
}
