import 'package:firebase_service/firebase_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import '../bloc/replies_bloc.dart';
import '../bloc/replies_event.dart';
import '../bloc/replies_state.dart';
import '../widgets/reply_card.dart';

class TopicDetailPage extends StatefulWidget {
  const TopicDetailPage({super.key, required this.topicId, required this.topic});
  final String topicId;
  final Topic topic;
  @override State<TopicDetailPage> createState() => _TopicDetailPageState();
}

class _TopicDetailPageState extends State<TopicDetailPage> {
  final _replyController = TextEditingController();

  @override
  void dispose() {
    _replyController.dispose();
    super.dispose();
  }

  void _sendReply(BuildContext context) {
    final text = _replyController.text.trim();
    if (text.isEmpty) return;
    context.read<RepliesBloc>().add(ReplyAddRequested(
      topicId: widget.topicId,
      body: text,
    ));
    _replyController.clear();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.topic.title, overflow: TextOverflow.ellipsis)),
      body: Column(
        children: [
          Expanded(
            child: CustomScrollView(
              slivers: [
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(widget.topic.title,
                            style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold)),
                        const SizedBox(height: 4),
                        Text(
                          'By ${widget.topic.authorName} · ${DateFormat('d MMM yyyy').format(widget.topic.createdAt)}',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                        const SizedBox(height: 12),
                        Text(widget.topic.body),
                        const Divider(height: 32),
                        Text('Replies', style: Theme.of(context).textTheme.titleMedium),
                      ],
                    ),
                  ),
                ),
                BlocBuilder<RepliesBloc, RepliesState>(
                  builder: (context, state) {
                    if (state.status == RepliesStatus.loading) {
                      return const SliverToBoxAdapter(
                        child: Center(child: CircularProgressIndicator()),
                      );
                    }
                    if (state.replies.isEmpty) {
                      return const SliverToBoxAdapter(
                        child: Padding(
                          padding: EdgeInsets.all(16),
                          child: Text('No replies yet. Be the first!'),
                        ),
                      );
                    }
                    return SliverList(
                      delegate: SliverChildBuilderDelegate(
                        (context, index) => ReplyCard(reply: state.replies[index]),
                        childCount: state.replies.length,
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          BlocBuilder<RepliesBloc, RepliesState>(
            builder: (context, state) => Padding(
              padding: EdgeInsets.only(
                left: 16, right: 8, top: 8,
                bottom: MediaQuery.of(context).viewInsets.bottom + 8,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _replyController,
                      decoration: const InputDecoration(
                        hintText: 'Write a reply...',
                        border: OutlineInputBorder(),
                        isDense: true,
                      ),
                      maxLines: 3,
                      minLines: 1,
                    ),
                  ),
                  const SizedBox(width: 8),
                  state.isPosting
                      ? const CircularProgressIndicator()
                      : IconButton.filled(
                          icon: const Icon(Icons.send),
                          onPressed: () => _sendReply(context),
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
