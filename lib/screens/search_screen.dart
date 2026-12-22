import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:trackers_app/config/routes/route_location.dart';
import 'package:trackers_app/config/theme/app_tokens.dart';
import 'package:trackers_app/data/data.dart';
import 'package:trackers_app/providers/providers.dart';
import 'package:trackers_app/widgets/widgets.dart';

class SearchScreen extends ConsumerStatefulWidget {
  const SearchScreen({super.key});

  @override
  ConsumerState<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends ConsumerState<SearchScreen> {
  final TextEditingController _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final query = _searchController.text.trim().toLowerCase();
    final tasks = ref.watch(taskProvider).tasks;
    final results = query.isEmpty
        ? const <Task>[]
        : tasks
            .where((task) =>
                task.title.toLowerCase().contains(query) ||
                task.note.toLowerCase().contains(query))
            .toList();

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: TextField(
          controller: _searchController,
          autofocus: true,
          onChanged: (_) => setState(() {}),
          decoration: const InputDecoration(
            hintText: 'Search your tasks...',
            border: InputBorder.none,
          ),
        ),
        actions: [
          if (query.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.close),
              tooltip: 'Clear search',
              onPressed: () => setState(_searchController.clear),
            ),
        ],
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: Divider(height: 1),
        ),
      ),
      body: results.isEmpty
          ? EmptyState(
              icon: query.isEmpty ? Icons.search : Icons.search_off,
              message:
                  query.isEmpty ? 'Search by title or note' : 'No tasks found',
            )
          : ListView.separated(
              padding: const EdgeInsets.all(AppSpacing.lg),
              itemCount: results.length,
              separatorBuilder: (_, __) =>
                  const SizedBox(height: AppSpacing.sm),
              itemBuilder: (context, index) {
                final task = results[index];
                return TaskCard(
                  task: task,
                  onTap: () =>
                      context.push(RouteLocation.modifyTask, extra: task),
                  onToggle: () => ref.read(taskProvider.notifier).updateTask(
                      task.copyWith(isCompleted: !task.isCompleted)),
                );
              },
            ),
    );
  }
}
