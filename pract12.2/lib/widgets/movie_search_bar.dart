import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/movie_provider.dart';

class MovieSearchBar extends StatefulWidget {
  const MovieSearchBar({super.key});

  @override
  State<MovieSearchBar> createState() => _MovieSearchBarState();
}

class _MovieSearchBarState extends State<MovieSearchBar> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _onChanged(String value) {
    setState(() {});
    context.read<MovieProvider>().searchMovies(value);
  }

  void _onClear() {
    _controller.clear();
    setState(() {});
    context.read<MovieProvider>().clearSearch();
  }

  @override
  Widget build(BuildContext context) {
    final isSearching = context.select<MovieProvider, bool>(
      (provider) => provider.isSearching,
    );
    final hasText = _controller.text.isNotEmpty;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
      child: TextField(
        key: const Key('movie_search_field'),
        controller: _controller,
        onChanged: _onChanged,
        textInputAction: TextInputAction.search,
        style: const TextStyle(color: Colors.white),
        decoration: InputDecoration(
          hintText: 'Пошук фільмів...',
          hintStyle: TextStyle(color: Colors.white.withValues(alpha: 0.48)),
          prefixIcon: const Icon(
            Icons.search_rounded,
            color: Color(0xFFE11D48),
          ),
          suffixIcon: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              if (isSearching)
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 10),
                  child: SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      key: Key('movie_search_loading'),
                      strokeWidth: 2.2,
                      color: Color(0xFFFBBF24),
                    ),
                  ),
                ),
              if (hasText)
                IconButton(
                  key: const Key('movie_search_clear_btn'),
                  tooltip: 'Очистити пошук',
                  icon: const Icon(Icons.clear, color: Colors.white70),
                  onPressed: _onClear,
                ),
            ],
          ),
          filled: true,
          fillColor: const Color(0xFF1E1B24),
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 14,
          ),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: BorderSide(
              color: Colors.white.withValues(alpha: 0.08),
            ),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: BorderSide(
              color: Colors.white.withValues(alpha: 0.08),
            ),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: const BorderSide(
              color: Color(0xFFE11D48),
              width: 1.5,
            ),
          ),
        ),
      ),
    );
  }
}