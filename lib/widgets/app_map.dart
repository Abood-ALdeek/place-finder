import 'dart:io';

import 'package:flutter_map/flutter_map.dart';
import 'package:http/io_client.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';

import '../main.dart';

/// Map tiles are fetched over at most 6 connections at a time, like a web
/// browser. Opening dozens at once made downloads stall, leaving a grey map.
final _tiles = NetworkTileProvider(
  httpClient: IOClient(
    HttpClient()
      ..maxConnectionsPerHost = 6
      ..connectionTimeout = const Duration(seconds: 15)
      ..idleTimeout = const Duration(seconds: 30),
  ),
);

/// The colourful Geoapify map used on every screen.
class AppMap extends StatelessWidget {
  const AppMap({
    super.key,
    required this.controller,
    required this.center,
    this.zoom = 14,
    this.layers = const [],
    this.onReady,
    this.onTap,
  });

  final MapController controller;
  final LatLng center;
  final double zoom;
  final List<Widget> layers;
  final VoidCallback? onReady;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final places = AppServices.of(context).places;
    return FlutterMap(
      mapController: controller,
      options: MapOptions(
        initialCenter: center,
        initialZoom: zoom,
        onMapReady: onReady,
        onTap: onTap == null ? null : (_, _) => onTap!(),
        interactionOptions: const InteractionOptions(flags: InteractiveFlag.all & ~InteractiveFlag.rotate),
      ),
      children: [
        TileLayer(
          urlTemplate: places.tileUrl,
          retinaMode: RetinaMode.isHighDensity(context),
          userAgentPackageName: 'com.placefinder.place_finder',
          tileProvider: _tiles,
        ),
        ...layers,
        const Align(
          alignment: AlignmentDirectional.bottomStart,
          child: Padding(
            padding: EdgeInsets.all(4),
            child: DecoratedBox(
              decoration: BoxDecoration(color: Color(0xAAFFFFFF)),
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                child: Text(
                  'Powered by Geoapify · © OpenMapTiles © OpenStreetMap',
                  textDirection: TextDirection.ltr,
                  style: TextStyle(fontSize: 9, color: Color(0xFF555555)),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Bounds of [points] (at least two), for fitting the camera.
CameraFit? fitPoints(List<LatLng> points, EdgeInsets padding) {
  if (points.length < 2) return null;
  return CameraFit.coordinates(coordinates: points, padding: padding, maxZoom: 17);
}
