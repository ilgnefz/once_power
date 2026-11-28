class NormalInfo({
  required final String match,
  required final String modify,
  required final bool isLength,
  required final bool ignoreCase,
}) {
  @override
  String toString() =>
      'NormalInfo(match: $match, modify: $modify, isLength: $isLength, ignoreCase: $ignoreCase)';
}
