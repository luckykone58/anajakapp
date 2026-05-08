import '../../core/helpers/result.dart';
import '../models/membership_plan_model.dart';
import 'api_client.dart';

class MembershipPlanService {
  MembershipPlanService(this._api);

  final ApiClient _api;

  /// GET getMemberships. Returns list of plans ordered by menu_order ASC.
  Future<Result<List<MembershipPlanModel>>> getMemberships() async {
    final result = await _api.get('getMemberships');
    if (result case Failure(message: final msg, statusCode: final code)) {
      return Failure(msg, code);
    }
    final data = (result as Success).data;
    final success = data['success'];
    if (success != 1) {
      return const Failure('Failed to load plans');
    }
    final list = data['data'];
    if (list is! List) {
      return const Failure('Invalid plans data');
    }
    final plans = <MembershipPlanModel>[];
    for (final e in list) {
      if (e is Map<String, dynamic>) {
        plans.add(MembershipPlanModel.fromJson(e));
      }
    }
    return Success(plans);
  }
}
