class AgeRatingInfo {
  const AgeRatingInfo({
    required this.shortLabel,
    required this.explanation,
  });

  final String shortLabel;
  final String explanation;
}

AgeRatingInfo describeAgeRating(String? rawRating) {
  final normalized = (rawRating ?? '').trim().toUpperCase();

  switch (normalized) {
    case 'G':
      return const AgeRatingInfo(
        shortLabel: 'All ages • G',
        explanation: 'Suitable for general audiences.',
      );
    case 'PG':
      return const AgeRatingInfo(
        shortLabel: 'Parental guidance • PG',
        explanation: 'Some material may not be suitable for young children.',
      );
    case 'PG-13':
      return const AgeRatingInfo(
        shortLabel: 'Ages 13+ • PG-13',
        explanation: 'Parents are strongly cautioned for children under 13.',
      );
    case 'R':
      return const AgeRatingInfo(
        shortLabel: 'Ages 17+ • R',
        explanation: 'Under 17 requires an accompanying parent or adult guardian.',
      );
    case 'NC-17':
      return const AgeRatingInfo(
        shortLabel: 'Adults only • NC-17',
        explanation: 'No one age 17 and under admitted.',
      );
    case 'TV-Y':
      return const AgeRatingInfo(
        shortLabel: 'Young children • TV-Y',
        explanation: 'Designed for all children.',
      );
    case 'TV-Y7':
      return const AgeRatingInfo(
        shortLabel: 'Ages 7+ • TV-Y7',
        explanation: 'Designed for children age 7 and above.',
      );
    case 'TV-G':
      return const AgeRatingInfo(
        shortLabel: 'All ages • TV-G',
        explanation: 'Suitable for general audiences.',
      );
    case 'TV-PG':
      return const AgeRatingInfo(
        shortLabel: 'Parental guidance • TV-PG',
        explanation: 'May contain material parents may find unsuitable for younger children.',
      );
    case 'TV-14':
      return const AgeRatingInfo(
        shortLabel: 'Ages 14+ • TV-14',
        explanation: 'May be unsuitable for children under 14.',
      );
    case 'TV-MA':
      return const AgeRatingInfo(
        shortLabel: 'Adults • TV-MA',
        explanation: 'Designed for mature audiences.',
      );
    default:
      return AgeRatingInfo(
        shortLabel: normalized.isEmpty || normalized == 'N/A'
            ? 'Age rating unavailable'
            : 'Age rating • $normalized',
        explanation: 'The provider did not supply a familiar age classification.',
      );
  }
}
