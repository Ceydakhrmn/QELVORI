import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/theme/app_colors.dart';
import '../../notes/presentation/notes_list_controller.dart';
import '../data/search_repository.dart';
import '../domain/search_hit.dart';

/// Searches note titles and content while the user types.
class SearchScreen extends ConsumerStatefulWidget {
  const SearchScreen({super.key, this.debounce = const Duration(milliseconds: 350)});

  final Duration debounce;

  @override
  ConsumerState<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends ConsumerState<SearchScreen> {
  final _query = TextEditingController();
  Timer? _timer;
  String _searched = '';
  List<SearchHit>? _hits;
  String? _error;
  bool _loading = false;

  @override
  void dispose() {
    _timer?.cancel();
    _query.dispose();
    super.dispose();
  }

  void _changed(String text) {
    _timer?.cancel();
    _timer = Timer(widget.debounce, () => _search(text.trim()));
  }

  Future<void> _search(String query) async {
    if (query == _searched && _error == null) {
      return;
    }
    _searched = query;
    if (query.isEmpty) {
      setState(() {
        _hits = null;
        _error = null;
        _loading = false;
      });
      return;
    }
    setState(() => _loading = true);
    try {
      final hits = await ref.read(searchRepositoryProvider).search(query);
      // ignore answers to a query the user has typed past
      if (mounted && query == _searched) {
        setState(() {
          _hits = hits;
          _error = null;
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted && query == _searched) {
        setState(() {
          _error = ApiException.from(e).message;
          _loading = false;
        });
      }
    }
  }

  Future<void> _open(SearchHit hit) async {
    await context.push('/note/${hit.id}');
    ref.read(notesChangedProvider.notifier).changed();
    // the note may have changed; search again so titles and snippets are current
    if (mounted && _searched.isNotEmpty) {
      final query = _searched;
      _searched = '';
      await _search(query);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: TextField(
          controller: _query,
          autofocus: true,
          textInputAction: TextInputAction.search,
          decoration: const InputDecoration(
            hintText: 'Search notes',
            border: InputBorder.none,
            enabledBorder: InputBorder.none,
            focusedBorder: InputBorder.none,
            filled: false,
          ),
          onChanged: _changed,
          onSubmitted: (text) {
            _timer?.cancel();
            _search(text.trim());
          },
        ),
        actions: [
          ListenableBuilder(
            listenable: _query,
            builder: (context, _) => _query.text.isEmpty
                ? const SizedBox.shrink()
                : IconButton(
                    tooltip: 'Clear',
                    icon: const Icon(Icons.close),
                    onPressed: () {
                      _query.clear();
                      _changed('');
                    },
                  ),
          ),
        ],
        bottom: _loading
            ? const PreferredSize(preferredSize: Size.fromHeight(2), child: LinearProgressIndicator(minHeight: 2))
            : null,
      ),
      body: _buildBody(context),
    );
  }

  Widget _buildBody(BuildContext context) {
    final theme = Theme.of(context);
    Widget message(String text) => Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Text(text, textAlign: TextAlign.center, style: theme.textTheme.bodyMedium),
      ),
    );
    if (_error != null) {
      return message(_error!);
    }
    final hits = _hits;
    if (hits == null) {
      return message('Type to search the titles and text of your notes.');
    }
    if (hits.isEmpty) {
      return message('No notes match "$_searched".');
    }
    // the darker orange tone: plain orange on peach would be hard to read
    final highlight = TextStyle(
      fontWeight: FontWeight.w800,
      backgroundColor: context.colors.primaryLight,
      color: context.colors.primaryText,
    );
    return ListView.separated(
      itemCount: hits.length,
      separatorBuilder: (_, _) => const Divider(height: 1),
      itemBuilder: (context, index) {
        final hit = hits[index];
        return ListTile(
          onTap: () => _open(hit),
          title: Text(hit.title, maxLines: 1, overflow: TextOverflow.ellipsis),
          subtitle: hit.snippet.isEmpty
              ? null
              : Text.rich(
                  TextSpan(
                    children: [
                      for (final part in splitMarks(hit.snippet))
                        TextSpan(text: part.text, style: part.match ? highlight : null),
                    ],
                  ),
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                ),
          trailing: hit.archived ? const Tooltip(message: 'Archived', child: Icon(Icons.archive_outlined)) : null,
        );
      },
    );
  }
}
