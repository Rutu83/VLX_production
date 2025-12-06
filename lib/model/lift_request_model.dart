import 'lift_model.dart';

enum RequestStatus { pending, accepted, rejected, completed }

class LiftRequest {
  final String id;
  final Lift lift;
  final RequestStatus status;
  final String? driverPhoneNumber; // Only available when accepted

  LiftRequest({
    required this.id,
    required this.lift,
    required this.status,
    this.driverPhoneNumber,
  });
}