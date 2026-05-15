import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../bloc/topics_bloc.dart';
import '../bloc/topics_event.dart';
import '../bloc/topics_state.dart';

class CreateTopicPage extends StatefulWidget {
  const CreateTopicPage({super.key});
  @override State<CreateTopicPage> createState() => _CreateTopicPageState();
}

class _CreateTopicPageState extends State<CreateTopicPage> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _bodyController = TextEditingController();

  @override
  void dispose() {
    _titleController.dispose();
    _bodyController.dispose();
    super.dispose();
  }

  void _submit() {
    if (_formKey.currentState?.validate() ?? false) {
      context.read<TopicsBloc>().add(TopicCreateRequested(
        title: _titleController.text,
        body: _bodyController.text,
      ));
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<TopicsBloc, TopicsState>(
      listener: (context, state) {
        if (state.errorMessage != null) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(state.errorMessage!), backgroundColor: Colors.red),
          );
        }
        if (!state.isCreating && state.status == TopicsStatus.success && state.errorMessage == null) {
          Navigator.of(context).pop();
        }
      },
      child: Scaffold(
        appBar: AppBar(title: const Text('New Topic')),
        body: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              TextFormField(
                controller: _titleController,
                decoration: const InputDecoration(
                  labelText: 'Title',
                  border: OutlineInputBorder(),
                ),
                maxLength: 150,
                validator: (v) {
                  if (v == null || v.trim().isEmpty) return 'Title is required';
                  if (v.trim().length < 5) return 'Title must be at least 5 characters';
                  return null;
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _bodyController,
                decoration: const InputDecoration(
                  labelText: 'Body',
                  alignLabelWithHint: true,
                  border: OutlineInputBorder(),
                ),
                maxLines: 8,
                maxLength: 2000,
                validator: (v) {
                  if (v == null || v.trim().isEmpty) return 'Body is required';
                  if (v.trim().length < 10) return 'Body must be at least 10 characters';
                  return null;
                },
              ),
              const SizedBox(height: 16),
              BlocBuilder<TopicsBloc, TopicsState>(
                builder: (context, state) => FilledButton(
                  onPressed: state.isCreating ? null : _submit,
                  child: state.isCreating
                      ? const SizedBox(height: 20, width: 20,
                          child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                      : const Text('Post Topic'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
