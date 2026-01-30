import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:location/location.dart';

class MapScreen extends StatefulWidget {
  const MapScreen({super.key});

  @override
  State<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen> {
  final Completer<GoogleMapController> _controller =
      Completer<GoogleMapController>();
  final Location _location = Location();

 
  static const CameraPosition _kGooglePlex = CameraPosition(
    target: LatLng(37.42796133580664, -122.085749655962),
    zoom: 14.4746,
  );

  
  Set<Marker> _markers = {};
  Set<Polyline> _polylines = {};
  List<LatLng> _polylineCoordinates = [];

  
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _requestPermissionAndStart();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _requestPermissionAndStart() async {
    bool serviceEnabled;
    PermissionStatus permissionGranted;

    serviceEnabled = await _location.serviceEnabled();
    if (!serviceEnabled) {
      serviceEnabled = await _location.requestService();
      if (!serviceEnabled) {
        return;
      }
    }

    permissionGranted = await _location.hasPermission();
    if (permissionGranted == PermissionStatus.denied) {
      permissionGranted = await _location.requestPermission();
      if (permissionGranted != PermissionStatus.granted) {
        return;
      }
    }

    
    await _updateLocation();

   
    _timer = Timer.periodic(const Duration(seconds: 10), (timer) {
      _updateLocation();
    });
  }

  Future<void> _updateLocation() async {
    try {
      final LocationData locationData = await _location.getLocation();
      final LatLng currentLatLng = LatLng(
        locationData.latitude!,
        locationData.longitude!,
      );

     
      final List<LatLng> newPolylineCoordinates = List.from(
        _polylineCoordinates,
      )..add(currentLatLng);

      setState(() {
        _polylineCoordinates = newPolylineCoordinates;

        // Update Marker
        _markers = {
          Marker(
            markerId: const MarkerId('currentLocation'),
            position: currentLatLng,
            infoWindow: InfoWindow(
              title: "My current location",
              snippet:
                  "${currentLatLng.latitude.toStringAsFixed(4)}, ${currentLatLng.longitude.toStringAsFixed(4)}",
            ),
          ),
        };

      
        _polylines = {
          Polyline(
            polylineId: const PolylineId('tracking'),
            color: Colors.blue,
            width: 5,
            points: _polylineCoordinates,
          ),
        };
      });

      // Animate Camera
      final GoogleMapController controller = await _controller.future;
      controller.animateCamera(
        CameraUpdate.newCameraPosition(
          CameraPosition(
            target: currentLatLng,
            zoom: 17.0, 
          ),
        ),
      );
    } catch (e) {
      debugPrint("Error getting location: $e");
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Google Maps Tracking')),
      body: GoogleMap(
        mapType: MapType.normal,
        initialCameraPosition:
            _kGooglePlex,
        onMapCreated: (GoogleMapController controller) {
          _controller.complete(controller);
        },
        markers: _markers,
        polylines: _polylines,
        myLocationEnabled:
            true,
        myLocationButtonEnabled: true,
      ),
    );
  }
}
