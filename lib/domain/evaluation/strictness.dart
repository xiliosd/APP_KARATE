/// How demanding the evaluation is: scales every criterion's tolerance.
enum Strictness {
  flexible(1.5),
  normal(1.0),
  strict(0.7);

  const Strictness(this.toleranceFactor);

  final double toleranceFactor;
}
