import 'package:equatable/equatable.dart';
import 'package:firebase_service/firebase_service.dart';

abstract class RepliesEvent extends Equatable {
  const RepliesEvent();
  @override List<Object?> get props => [];
}

class RepliesSubscribed extends RepliesEvent {
  final String topicId;
  const RepliesSubscribed(this.topicId);
  @override List<Object?> get props => [topicId];
}

class ReplyAddRequested extends RepliesEvent {
  final String topicId;
  final String body;
  const ReplyAddRequested({required this.topicId, required this.body});
  @override List<Object?> get props => [topicId, body];
}

class RepliesUpdated extends RepliesEvent {
  final List<Reply> replies;
  const RepliesUpdated(this.replies);
  @override List<Object?> get props => [replies];
}
