class Movie {
  final int id;
  final String title;
  final String originalTitle;
  final int year;
  final String genre;
  final double rating;
  final String description;
  final String director;
  final int durationMin;
  final String country;
  final List<String> cast;
  final String imdbId;
  final String posterUrl;

  const Movie({
    required this.id,
    required this.title,
    this.originalTitle = '',
    required this.year,
    required this.genre,
    required this.rating,
    required this.description,
    required this.director,
    required this.durationMin,
    this.country = '',
    this.cast = const <String>[],
    this.imdbId = '',
    required this.posterUrl,
  });

  String get url {
    if (imdbId.isNotEmpty) {
      return Uri.https('www.imdb.com', '/title/$imdbId/').toString();
    }
    return Uri.https('www.imdb.com', '/find/', <String, String>{
      'q': originalTitle.isNotEmpty ? originalTitle : title,
    }).toString();
  }
}