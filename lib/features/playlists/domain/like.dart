import '../../library/domain/media_id.dart';

/// A liked track; together the likes make the "Liked songs" playlist (S-21).
final class Like {
  const Like({required this.trackId, required this.likedAt});

  final MediaId trackId;
  final DateTime likedAt;

  @override
  bool operator ==(Object other) =>
      other is Like && other.trackId == trackId && other.likedAt == likedAt;

  @override
  int get hashCode => Object.hash(trackId, likedAt);

  @override
  String toString() => 'Like($trackId)';
}
