import 'package:flutter/material.dart';

import '../models/movie_models.dart';
import '../services/admin_movie_management_service.dart';
import '../services/api_client.dart';

class EditMovieScreen extends StatefulWidget {
  const EditMovieScreen({
    super.key,
    required this.movie,
    required this.service,
  });

  final Movie movie;
  final AdminMovieManagementService service;

  @override
  State<EditMovieScreen> createState() => _EditMovieScreenState();
}

class _EditMovieScreenState extends State<EditMovieScreen> {
  late final TextEditingController _title;
  late final TextEditingController _year;
  late final TextEditingController _runtime;
  late final TextEditingController _rated;
  late final TextEditingController _director;
  late final TextEditingController _writer;
  late final TextEditingController _actors;
  late final TextEditingController _plot;
  late final TextEditingController _genres;
  late final TextEditingController _video720;
  late final TextEditingController _video1080;

  String _tier = 'Free';
  bool _saving = false;

  @override
  void initState() {
    super.initState();

    _title = TextEditingController(text: widget.movie.title);
    _year = TextEditingController(text: widget.movie.year ?? '');
    _runtime = TextEditingController(text: widget.movie.runtime ?? '');
    _rated = TextEditingController(text: widget.movie.rated ?? '');
    _director = TextEditingController(text: widget.movie.director ?? '');
    _writer = TextEditingController(text: widget.movie.writer ?? '');
    _actors = TextEditingController(text: widget.movie.actors ?? '');
    _plot = TextEditingController(text: widget.movie.plot ?? '');
    _genres = TextEditingController(text: widget.movie.genres.join(', '));

    final currentTier = widget.movie.minimumSubscriptionTier;
    _tier = ['Free', 'Standard', 'Premium'].contains(currentTier) ? currentTier : 'Free';

    String findSource(String quality) {
      for (final source in widget.movie.videoSources) {
        if (source.quality == quality) {
          return source.videoUrl;
        }
      }

      return '';
    }

    _video720 = TextEditingController(text: findSource('720p'));
    _video1080 = TextEditingController(text: findSource('1080p'));
  }

  @override
  void dispose() {
    _title.dispose();
    _year.dispose();
    _runtime.dispose();
    _rated.dispose();
    _director.dispose();
    _writer.dispose();
    _actors.dispose();
    _plot.dispose();
    _genres.dispose();
    _video720.dispose();
    _video1080.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() => _saving = true);

    try {
      final videoSources = <Map<String, dynamic>>[];

      if (_video720.text.trim().isNotEmpty) {
        videoSources.add({
          'quality': '720p',
          'videoUrl': _video720.text.trim(),
        });
      }

      if (_video1080.text.trim().isNotEmpty) {
        videoSources.add({
          'quality': '1080p',
          'videoUrl': _video1080.text.trim(),
        });
      }

      await widget.service.updateMovie(
        id: widget.movie.id,
        body: {
          'title': _title.text.trim(),
          'year': _year.text.trim(),
          'runtime': _runtime.text.trim(),
          'rated': _rated.text.trim(),
          'director': _director.text.trim(),
          'writer': _writer.text.trim(),
          'actors': _actors.text.trim(),
          'plot': _plot.text.trim(),

          // Requires JsonStringEnumConverter in Program.cs.
          // This sends "Free", "Standard", or "Premium".
          'minimumSubscriptionTier': _tier,

          'genres': _genres.text
              .split(',')
              .map((genre) => genre.trim())
              .where((genre) => genre.isNotEmpty)
              .toList(),
          'videoSources': videoSources,
        },
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Movie updated.')),
        );

        Navigator.of(context).pop(true);
      }
    } on ApiException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.message)),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.of(context).size.width >= 760;

    final fields = [
      TextField(controller: _title, decoration: const InputDecoration(labelText: 'Title')),
      TextField(controller: _year, decoration: const InputDecoration(labelText: 'Year')),
      TextField(controller: _runtime, decoration: const InputDecoration(labelText: 'Runtime')),
      TextField(controller: _rated, decoration: const InputDecoration(labelText: 'Rated')),
      TextField(controller: _director, decoration: const InputDecoration(labelText: 'Director')),
      TextField(controller: _writer, decoration: const InputDecoration(labelText: 'Writer')),
      TextField(controller: _actors, decoration: const InputDecoration(labelText: 'Actors')),
      TextField(controller: _genres, decoration: const InputDecoration(labelText: 'Genres, comma separated')),
      DropdownButtonFormField<String>(
        value: _tier,
        isExpanded: true,
        decoration: const InputDecoration(labelText: 'Minimum subscription'),
        items: const ['Free', 'Standard', 'Premium']
            .map((tier) => DropdownMenuItem(value: tier, child: Text(tier)))
            .toList(),
        onChanged: (value) {
          setState(() {
            _tier = value ?? 'Free';
          });
        },
      ),
      TextField(controller: _video720, decoration: const InputDecoration(labelText: '720p video URL')),
      TextField(controller: _video1080, decoration: const InputDecoration(labelText: '1080p video URL')),
    ];

    return Scaffold(
      appBar: AppBar(title: Text('Edit ${widget.movie.title}')),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 980),
              child: Column(
                children: [
                  if (wide)
                    Wrap(
                      spacing: 16,
                      runSpacing: 16,
                      children: fields
                          .map(
                            (field) => SizedBox(
                              width: 300,
                              child: field,
                            ),
                          )
                          .toList(),
                    )
                  else
                    Column(
                      children: fields
                          .map(
                            (field) => Padding(
                              padding: const EdgeInsets.only(bottom: 14),
                              child: field,
                            ),
                          )
                          .toList(),
                    ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: _plot,
                    minLines: 4,
                    maxLines: 8,
                    decoration: const InputDecoration(labelText: 'Plot'),
                  ),
                  const SizedBox(height: 24),
                  FilledButton.icon(
                    onPressed: _saving ? null : _save,
                    icon: Icon(_saving ? Icons.hourglass_top_rounded : Icons.save_rounded),
                    label: Text(_saving ? 'Saving...' : 'Save changes'),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
