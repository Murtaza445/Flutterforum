import 'package:equatable/equatable.dart';
import 'package:firebase_service/firebase_service.dart';

abstract class TopicsEvent extends Equatable {
  const TopicsEvent();
  @override List<Object?> get props => [];
}

class TopicsSubscribed extends TopicsEvent {}

class TopicCreateRequested extends TopicsEvent {
  final String title;
  final String body;
  const TopicCreateRequested({required this.title, required this.body});
  @override List<Object?> get props => [title, body];
}

class TopicsUpdated extends TopicsEvent {
  final List<Topic> topics;
  const TopicsUpdated(this.topics);
  @override List<Object?> get props => [topics];
}
