import 'package:flutter/foundation.dart';

import '../models/movie.dart';

class MovieProvider extends ChangeNotifier {
  static String _poster(String seed) {
    return Uri.https('picsum.photos', '/seed/$seed/400/600').toString();
  }

  static final List<Movie> defaultMovies = <Movie>[
    Movie(
      id: 1,
      title: 'Інтерстеллар',
      originalTitle: 'Interstellar',
      year: 2014,
      genre: 'Наукова фантастика',
      rating: 8.7,
      description:
          'Коли Земля опиняється на межі екологічної катастрофи, колишній пілот NASA Джозеф Купер разом із командою дослідників вирушає крізь кротовину поблизу Сатурна у пошуках нової придатної для життя планети.',
      director: 'Крістофер Нолан',
      durationMin: 169,
      country: 'США, Велика Британія',
      cast: const <String>[
        'Меттью Макконагі',
        'Енн Гетевей',
        'Джессіка Честейн',
        'Майкл Кейн',
      ],
      imdbId: 'tt0816692',
      posterUrl: _poster('interstellar_cinema'),
    ),
    Movie(
      id: 2,
      title: 'Довбуш',
      originalTitle: 'Dovbush',
      year: 2023,
      genre: 'Історичний екшн',
      rating: 7.3,
      description:
          'У Карпатах на початку XVIII століття жорстоке панування польської шляхти змушує гуцулів тікати в гори. Брати Олекса та Іван Довбуші стають опришками, а Олекса очолює визвольний рух за свободу та гідність свого народу.',
      director: 'Олесь Санін',
      durationMin: 124,
      country: 'Україна',
      cast: const <String>[
        'Сергій Стрельников',
        'Олексій Гнатковський',
        'Дар\'я Плахтій',
        'Агата Бузек',
      ],
      imdbId: 'tt21833376',
      posterUrl: _poster('dovbush_cinema'),
    ),
    Movie(
      id: 3,
      title: 'Початок',
      originalTitle: 'Inception',
      year: 2010,
      genre: 'Трилер',
      rating: 8.8,
      description:
          'Досвідчений злодій Дом Кобб, який спеціалізується на викраденні секретів із підсвідомості під час сну, отримує шанс повернутися додому за умови виконання майже неможливого завдання: закласти ідею в розум спадкоємця бізнес-імперії.',
      director: 'Крістофер Нолан',
      durationMin: 148,
      country: 'США, Велика Британія',
      cast: const <String>[
        'Леонардо ДіКапріо',
        'Джозеф Гордон-Левітт',
        'Елліот Пейдж',
        'Том Гарді',
      ],
      imdbId: 'tt1375666',
      posterUrl: _poster('inception_cinema'),
    ),
    Movie(
      id: 4,
      title: 'Тіні забутих предків',
      originalTitle: 'Shadows of Forgotten Ancestors',
      year: 1965,
      genre: 'Драма',
      rating: 7.8,
      description:
          'Поетична екранізація повісті Михайла Коцюбинського про трагічне кохання гуцула Івана Палійчука та Марічки Гутенюк на тлі давньої родової ворожнечі, гірських обрядів і карпатської природи.',
      director: 'Сергій Параджанов',
      durationMin: 97,
      country: 'Україна',
      cast: const <String>[
        'Іван Миколайчук',
        'Лариса Кадочникова',
        'Тетяна Бестаєва',
        'Спартак Багашвілі',
      ],
      imdbId: 'tt0058642',
      posterUrl: _poster('shadows_cinema'),
    ),
    Movie(
      id: 5,
      title: 'Дюна',
      originalTitle: 'Dune: Part One',
      year: 2021,
      genre: 'Наукова фантастика',
      rating: 8.0,
      description:
          'Молодий спадкоємець благородного дому Пол Атрід прибуває з родиною на пустельну планету Арракіс, єдине джерело найціннішої речовини галактики, де потрапляє у вир політичних інтриг і боротьби за виживання.',
      director: 'Дені Вільнев',
      durationMin: 155,
      country: 'США, Канада',
      cast: const <String>[
        'Тімоті Шаламе',
        'Ребекка Фергюсон',
        'Оскар Айзек',
        'Зендея',
      ],
      imdbId: 'tt1160419',
      posterUrl: _poster('dune_cinema'),
    ),
    Movie(
      id: 6,
      title: 'Темний лицар',
      originalTitle: 'The Dark Knight',
      year: 2008,
      genre: 'Бойовик',
      rating: 9.1,
      description:
          'Бетмен, лейтенант Джеймс Гордон і окружний прокурор Гарві Дент об\'єднують зусилля для ліквідації злочинності в Готемі, але стикаються з хаосом, який розпалює непередбачуваний злочинний геній Джокер.',
      director: 'Крістофер Нолан',
      durationMin: 152,
      country: 'США, Велика Британія',
      cast: const <String>[
        'Крістіан Бейл',
        'Гіт Леджер',
        'Аарон Екгарт',
        'Майкл Кейн',
        'Гарі Олдман',
      ],
      imdbId: 'tt0468569',
      posterUrl: _poster('dark_knight_cinema'),
    ),
    Movie(
      id: 7,
      title: 'Кіборги',
      originalTitle: 'Cyborgs: Heroes Never Die',
      year: 2017,
      genre: 'Воєнна драма',
      rating: 7.5,
      description:
          'Історія двотижневого бойового чергування українських добровольців у вересні 2014 року під час оборони Донецького аеропорту: їхні бої, суперечки про майбутнє країни та незламне бойове братерство.',
      director: 'Ахтем Сеітаблаєв',
      durationMin: 112,
      country: 'Україна',
      cast: const <String>[
        'В\'ячеслав Довженко',
        'Макар Тихомиров',
        'Андрій Ісаєнко',
        'Віктор Жданов',
      ],
      imdbId: 'tt7691572',
      posterUrl: _poster('cyborgs_cinema'),
    ),
    Movie(
      id: 8,
      title: 'Паразити',
      originalTitle: 'Parasite',
      year: 2019,
      genre: 'Соціальна драма',
      rating: 8.5,
      description:
          'Незаможна родина Кім винахідливо влаштовується працювати в розкішний маєток заможних Паків, приховуючи родинні зв\'язки, доки несподіване відкриття в підвалі будинку не перетворює їхній план на напружений трилер.',
      director: 'Пон Джун Хо',
      durationMin: 132,
      country: 'Південна Корея',
      cast: const <String>[
        'Сон Кан Хо',
        'Лі Сон Гюн',
        'Чо Йо Джон',
        'Чхве У Сік',
      ],
      imdbId: 'tt6751668',
      posterUrl: _poster('parasite_cinema'),
    ),
    Movie(
      id: 9,
      title: 'Оппенгеймер',
      originalTitle: 'Oppenheimer',
      year: 2023,
      genre: 'Біографія',
      rating: 8.3,
      description:
          'Біографічна драма про американського фізика-теоретика Дж. Роберта Оппенгеймера, його роль наукового керівника Мангеттенського проєкту зі створення атомної бомби та суперечливі слухання 1954 року.',
      director: 'Крістофер Нолан',
      durationMin: 180,
      country: 'США, Велика Британія',
      cast: const <String>[
        'Кілліан Мерфі',
        'Емілі Блант',
        'Метт Деймон',
        'Роберт Дауні-молодший',
      ],
      imdbId: 'tt15398776',
      posterUrl: _poster('oppenheimer_cinema'),
    ),
    Movie(
      id: 10,
      title: 'Матриця',
      originalTitle: 'The Matrix',
      year: 1999,
      genre: 'Кіберпанк',
      rating: 8.7,
      description:
          'Програміст і хакер Томас Андерсон на прізвисько Нео дізнається від загадкового Морфеуса, що навколишній світ є комп\'ютерною симуляцією, створеною машинами, і приєднується до опору за визволення людства.',
      director: 'Лана і Ліллі Вачовскі',
      durationMin: 136,
      country: 'США, Австралія',
      cast: const <String>[
        'Кіану Рівз',
        'Лоренс Фішберн',
        'Керрі-Енн Мосс',
        'Г\'юго Вівінг',
      ],
      imdbId: 'tt0133093',
      posterUrl: _poster('matrix_cinema'),
    ),
  ];

  final List<Movie> _movies;
  final Duration searchDelay;
  final Set<int> _favoriteIds = <int>{};

  String _searchQuery = '';
  bool _isSearching = false;
  bool _disposed = false;
  int _searchToken = 0;
  int _searchExecutions = 0;
  List<Movie> _filteredMovies;

  MovieProvider({
    List<Movie>? initialMovies,
    this.searchDelay = const Duration(milliseconds: 250),
  })  : _movies = List<Movie>.unmodifiable(initialMovies ?? defaultMovies),
        _filteredMovies = List<Movie>.unmodifiable(initialMovies ?? defaultMovies);

  List<Movie> get movies => _movies;

  String get searchQuery => _searchQuery;

  bool get isSearching => _isSearching;

  int get searchExecutions => _searchExecutions;

  List<Movie> get filteredMovies => _filteredMovies;

  Set<int> get favoriteIds => Set<int>.unmodifiable(_favoriteIds);

  List<Movie> get favoriteMovies =>
      _movies.where((movie) => _favoriteIds.contains(movie.id)).toList();

  bool isFavorite(int id) => _favoriteIds.contains(id);

  Future<void> searchMovies(String query) async {
    _searchQuery = query;
    final trimmed = query.trim();
    final token = ++_searchToken;

    if (trimmed.length < 2) {
      _isSearching = false;
      _filteredMovies = _movies;
      _safeNotify();
      return;
    }

    _searchExecutions++;
    _isSearching = true;
    _safeNotify();

    if (searchDelay > Duration.zero) {
      await Future<void>.delayed(searchDelay);
    }

    if (_disposed || token != _searchToken) {
      return;
    }

    final normalized = trimmed.toLowerCase();
    _filteredMovies = List<Movie>.unmodifiable(
      _movies.where((movie) {
        return movie.title.toLowerCase().contains(normalized) ||
            movie.originalTitle.toLowerCase().contains(normalized) ||
            movie.genre.toLowerCase().contains(normalized) ||
            movie.director.toLowerCase().contains(normalized) ||
            movie.year.toString().contains(normalized);
      }),
    );
    _isSearching = false;
    _safeNotify();
  }

  void clearSearch() {
    _searchToken++;
    _searchQuery = '';
    _isSearching = false;
    _filteredMovies = _movies;
    _safeNotify();
  }

  void toggleFavorite(int id) {
    if (_favoriteIds.contains(id)) {
      _favoriteIds.remove(id);
    } else {
      _favoriteIds.add(id);
    }
    _safeNotify();
  }

  void removeFavorite(int id) {
    if (_favoriteIds.remove(id)) {
      _safeNotify();
    }
  }

  void _safeNotify() {
    if (!_disposed) {
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _searchToken++;
    super.dispose();
  }
}