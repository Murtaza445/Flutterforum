import 'package:equatable/equatable.dart';
import 'package:firebase_service/firebase_service.dart';

enum RepliesStatus { initial, loading, success, failure }

class RepliesState extends Equatable {
  final RepliesStatus status;
  final List<Reply> replies;
  final bool isPosting;
  final String? errorMessage;

  const RepliesState({
    this.status = RepliesStatus.initial,
    this.replies = const [],
    this.isPosting = false,
    this.errorMessage,
  });

  RepliesState copyWith({
    RepliesStatus? status,
    List<Reply>? replies,
    bool? isPosting,
    String? errorMessage,
  }) => RepliesState(
    status: status ?? this.status,
    replies: replies ?? this.replies,
    isPosting: isPosting ?? this.isPosting,
    errorMessage: errorMessage,
  );

  @override List<Object?> get props => [status, replies, isPosting, errorMessage];
}
