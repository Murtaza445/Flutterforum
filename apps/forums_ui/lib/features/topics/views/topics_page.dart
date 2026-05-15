import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../bloc/topics_bloc.dart';
import '../bloc/topics_state.dart';
import '../../auth/bloc/auth_bloc.dart';
import '../../auth/bloc/auth_event.dart';
import '../widgets/topic_card.dart';

class TopicsPage extends StatelessWidget {
  const TopicsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return const _TopicsView();
  }
}

class _TopicsView extends StatelessWidget {
  const _TopicsView();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('FAST Forums'),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            tooltip: 'Sign Out',
            onPressed: () => context.read<AuthBloc>().add(AuthLogoutRequested()),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.go('/topics/create'),
        icon: const Icon(Icons.add),
        label: const Text('New Topic'),
      ),
      body: BlocBuilder<TopicsBloc, TopicsState>(
        builder: (context, state) {
          return AnimatedSwitcher(
            duration: const Duration(milliseconds: 300),
            child: _buildBody(context, state),
          );
        },
      ),
    );
  }

  Widget _buildBody(BuildContext context, TopicsState state) {
    if (state.status == TopicsStatus.loading) {
      return const Center(key: ValueKey('loading'), child: CircularProgressIndicator());
    }
    if (state.status == TopicsStatus.failure) {
      return Center(key: const ValueKey('failure'), child: Text('Error: ${state.errorMessage}'));
    }
    if (state.topics.isEmpty) {
      return const Center(
        key: ValueKey('empty'),
        child: Text('No topics yet. Start the first one!'),
      );
    }
    return ListView.separated(
      key: const ValueKey('list'),
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 80),
      itemCount: state.topics.length,
      separatorBuilder: (_, __) => const SizedBox(height: 8),
      itemBuilder: (context, index) {
        final topic = state.topics[index];
        return TopicCard(
          topic: topic,
          onTap: () => context.go('/topics/${topic.id}', extra: topic),
        );
      },
    );
  }
}
