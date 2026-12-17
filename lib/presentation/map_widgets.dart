import 'dart:async';
import 'dart:io' show Platform;

import 'package:flutter/foundation.dart' show Factory;
import 'package:flutter/gestures.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../domain/device.dart';
import '../domain/failure.dart';
import '../domain/place.dart';
import '../domain/task_repository.dart';
import 'labels.dart';

/// Widget tests have no map engine.
final mapsAvailable = !Platform.environment.containsKey('FLUTTER_TEST');

const _amman = LatLng(31.9539, 35.9106);

LatLng _latLng(GeoPoint p) => LatLng(p.lat, p.lng);

/// Opens Google Maps with directions to [to].
Future<void> openDirections(GeoPoint to) => launchUrl(
  Uri.parse(
    'https://www.google.com/maps/dir/?api=1&destination=${to.lat},${to.lng}',
  ),
  mode: LaunchMode.externalApplication,
);

/// A map card with a pin each for the shop, the pickup and the tasker.
class TaskMap extends StatelessWidget {
  const TaskMap({
    super.key,
    this.business,
    this.pickup,
    this.tasker,
    this.directions = false,
  });

  final Business? business;
  final GeoPoint? pickup;
  final GeoPoint? tasker;

  /// Buttons that open Google Maps navigation; only the tasker drives there.
  final bool directions;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final arabic = l10n.localeName == 'ar';
    final pins = [
      if (business case final b?)
        (b.location, b.label(arabic: arabic), BitmapDescriptor.hueRed),
      if (pickup case final p?) (p, l10n.pickupPin, BitmapDescriptor.hueAzure),
      if (tasker case final t?)
        (t, l10n.taskerLabel, BitmapDescriptor.hueGreen),
    ];
    if (pins.isEmpty) return const SizedBox.shrink();
    final shop = business?.location;

    return Card(
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            height: 200,
            child: mapsAvailable
                ? GoogleMap(
                    initialCameraPosition: CameraPosition(
                      target: _latLng(pins.first.$1),
                      zoom: 12,
                    ),
                    markers: {
                      for (final (point, title, hue) in pins)
                        Marker(
                          markerId: MarkerId(title),
                          position: _latLng(point),
                          infoWindow: InfoWindow(title: title),
                          icon: BitmapDescriptor.defaultMarkerWithHue(hue),
                        ),
                    },
                    onMapCreated: (map) => _fit(map, pins.map((p) => p.$1)),
                    gestureRecognizers: {
                      Factory<OneSequenceGestureRecognizer>(
                        EagerGestureRecognizer.new,
                      ),
                    },
                  )
                : const Placeholder(),
          ),
          if (directions && shop != null)
            TextButton.icon(
              onPressed: () => openDirections(shop),
              icon: const Icon(Icons.directions),
              label: Text(l10n.directionsToShop),
            ),
          if (pickup case final p? when directions)
            TextButton.icon(
              onPressed: () => openDirections(p),
              icon: const Icon(Icons.directions),
              label: Text(l10n.directionsToPickup),
            ),
        ],
      ),
    );
  }

  static Future<void> _fit(
    GoogleMapController map,
    Iterable<GeoPoint> points,
  ) async {
    if (points.length < 2) return;
    final lats = points.map((p) => p.lat);
    final lngs = points.map((p) => p.lng);
    double min(Iterable<double> v) => v.reduce((a, b) => a < b ? a : b);
    double max(Iterable<double> v) => v.reduce((a, b) => a > b ? a : b);
    // The map needs a frame to get its size before it can fit bounds.
    await Future<void>.delayed(const Duration(milliseconds: 300));
    await map.animateCamera(
      CameraUpdate.newLatLngBounds(
        LatLngBounds(
          southwest: LatLng(min(lats), min(lngs)),
          northeast: LatLng(max(lats), max(lngs)),
        ),
        48,
      ),
    );
  }
}

/// The partner shops of one category as pins; tapping one picks it.
class ShopMap extends StatelessWidget {
  const ShopMap({super.key, required this.shops, required this.onPicked});

  final List<Business> shops;
  final ValueChanged<Business> onPicked;

  @override
  Widget build(BuildContext context) {
    final arabic = context.l10n.localeName == 'ar';
    if (!mapsAvailable) {
      return const SizedBox(height: 200, child: Placeholder());
    }
    return SizedBox(
      height: 220,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: GoogleMap(
          initialCameraPosition: const CameraPosition(target: _amman, zoom: 11),
          markers: {
            for (final shop in shops)
              Marker(
                markerId: MarkerId(shop.id),
                position: _latLng(shop.location),
                infoWindow: InfoWindow(title: shop.label(arabic: arabic)),
                onTap: () => onPicked(shop),
              ),
          },
          gestureRecognizers: {
            Factory<OneSequenceGestureRecognizer>(EagerGestureRecognizer.new),
          },
        ),
      ),
    );
  }
}

/// Search for an address, then fine-tune by moving the map under the pin.
class MapPickerScreen extends StatefulWidget {
  const MapPickerScreen({super.key, required this.title, this.initial});

  final String title;
  final GeoPoint? initial;

  @override
  State<MapPickerScreen> createState() => _MapPickerScreenState();
}

class _MapPickerScreenState extends State<MapPickerScreen> {
  final _search = TextEditingController();
  GoogleMapController? _map;
  late var _center = widget.initial == null ? _amman : _latLng(widget.initial!);
  var _suggestions = <PlaceSuggestion>[];
  ({LatLng at, String address})? _found;
  var _locationAllowed = false;
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    context.read<Locator?>()?.allow().then((allowed) {
      if (mounted) setState(() => _locationAllowed = allowed);
    });
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _search.dispose();
    super.dispose();
  }

  String get _language => context.l10n.localeName;

  void _onTyped(String text) {
    _debounce?.cancel();
    // Each search is a paid Google request, so wait for a pause in typing.
    _debounce = Timer(const Duration(milliseconds: 400), () async {
      final query = text.trim();
      if (query.length < 3) {
        setState(() => _suggestions = []);
        return;
      }
      try {
        final found = await context.read<TaskRepository>().searchPlaces(
          query,
          _language,
        );
        if (mounted && _search.text.trim() == query) {
          setState(() => _suggestions = found);
        }
      } on Failure catch (failure) {
        if (mounted) context.showError(failure.code);
      }
    });
  }

  Future<void> _choose(PlaceSuggestion suggestion) async {
    FocusScope.of(context).unfocus();
    setState(() => _suggestions = []);
    try {
      final place = await context.read<TaskRepository>().placeLocation(
        suggestion.id,
        _language,
      );
      final at = _latLng(place.point);
      setState(() => _found = (at: at, address: place.address));
      await _map?.animateCamera(CameraUpdate.newLatLngZoom(at, 17));
    } on Failure catch (failure) {
      if (mounted) context.showError(failure.code);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final found = _found;
    // The searched address only describes the pin while it stays close.
    final address =
        found != null &&
            (found.at.latitude - _center.latitude).abs() < 0.002 &&
            (found.at.longitude - _center.longitude).abs() < 0.002
        ? found.address
        : null;

    return Scaffold(
      appBar: AppBar(title: Text(widget.title)),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: TextField(
              controller: _search,
              onChanged: _onTyped,
              decoration: InputDecoration(
                prefixIcon: const Icon(Icons.search),
                hintText: l10n.searchAddress,
              ),
            ),
          ),
          Expanded(
            child: Stack(
              alignment: Alignment.center,
              children: [
                if (mapsAvailable)
                  GoogleMap(
                    initialCameraPosition: CameraPosition(
                      target: _center,
                      zoom: widget.initial == null ? 12 : 17,
                    ),
                    myLocationEnabled: _locationAllowed,
                    myLocationButtonEnabled: _locationAllowed,
                    onMapCreated: (map) => _map = map,
                    onCameraMove: (camera) =>
                        setState(() => _center = camera.target),
                  ),
                // The tip of the pin marks the centre of the map.
                const Padding(
                  padding: EdgeInsets.only(bottom: 40),
                  child: Icon(Icons.location_pin, size: 48, color: Colors.red),
                ),
                if (_suggestions.isNotEmpty)
                  Positioned(
                    top: 0,
                    left: 12,
                    right: 12,
                    child: Card(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          for (final s in _suggestions)
                            ListTile(
                              leading: const Icon(Icons.place_outlined),
                              title: Text(s.main),
                              subtitle: Text(s.secondary),
                              onTap: () => _choose(s),
                            ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: FilledButton(
                onPressed: () => Navigator.of(context).pop<PickedPlace>((
                  point: (lat: _center.latitude, lng: _center.longitude),
                  address: address ?? '',
                )),
                child: Text(l10n.usePin),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
