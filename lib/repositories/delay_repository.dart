import '../models/delay_model.dart';
import '../services/delay_service.dart';

class DelayRepository {
  final DelayService _service = DelayService();

  Future<void> add(DelayModel delay) => _service.add(delay);

  Future<void> update(DelayModel delay) => _service.update(delay);

  Future<void> delete(String delayId) => _service.delete(delayId);

  Stream<List<DelayModel>> stream() => _service.stream();
}
