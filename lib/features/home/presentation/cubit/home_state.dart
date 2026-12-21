import '../../../../core/data/models/user_profile.dart';
import '../../data/models/home_summary.dart';

enum HomeStatus { initial, loading, loaded, disconnected, error }

class HomeState {
  const HomeState(
    this.status, {
    this.summary,
    this.profile,
    this.message,
    this.waterCups = 0,
    this.waterTargetCups = 8,
  });

  final HomeStatus status;
  final HomeSummary? summary;
  final UserProfile? profile;
  final String? message;
  final int waterCups;
  final int waterTargetCups;
}
