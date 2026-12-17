import 'task_request.dart';

typedef GeoPoint = ({double lat, double lng});

/// A partner shop customers pick instead of typing a place.
class Business {
  const Business({
    required this.id,
    required this.categories,
    required this.name,
    required this.nameAr,
    required this.branch,
    required this.branchAr,
    required this.location,
  });

  final String id;
  final Set<TaskCategory> categories;
  final String name;
  final String nameAr;
  final String branch;
  final String branchAr;
  final GeoPoint location;

  String label({required bool arabic}) =>
      arabic ? '$nameAr، $branchAr' : '$name, $branch';
}

/// One address suggestion from the pickup search box.
typedef PlaceSuggestion = ({String id, String main, String secondary});

/// A point the customer chose on the map, with a readable address.
typedef PickedPlace = ({GeoPoint point, String address});
