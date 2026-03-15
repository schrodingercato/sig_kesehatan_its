import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:geolocator/geolocator.dart';
import 'dart:ui'; // Untuk BackdropFilter (Glassmorphism)

/// 1. MODUL DATA (MODEL)
/// Memisahkan antara struktur data dan logika tampilan (Clean Code)
class HealthFacility {
  final String name;
  final String category; // 'Rumah Sakit' atau 'Puskesmas'
  final String specialty;
  final LatLng position;
  final String phone;

  HealthFacility({
    required this.name,
    required this.category,
    required this.specialty,
    required this.position,
    required this.phone,
  });
}

void main() => runApp(
  MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: ThemeData(
      useMaterial3: true,
      colorSchemeSeed: Colors.blue,
      fontFamily: 'Roboto',
    ),
    home: SIGKesehatan(),
  ),
);

class SIGKesehatan extends StatefulWidget {
  @override
  _SIGKesehatanState createState() => _SIGKesehatanState();
}

class _SIGKesehatanState extends State<SIGKesehatan>
    with TickerProviderStateMixin {
  // Koordinat Default (ITS Surabaya)
  LatLng _userPosition = LatLng(-7.2756, 112.7932);
  final MapController _mapController = MapController();
  String _searchQuery = "";
  String _selectedCategory = "Semua";

  /// 2. DATA RIIL SURABAYA (SIG KESEHATAN)
  final List<HealthFacility> _facilities = [
    HealthFacility(
      name: "RS Universitas Airlangga",
      category: "Rumah Sakit",
      specialty: "Umum & Pendidikan",
      position: LatLng(-7.2683, 112.7844),
      phone: "031-5916290",
    ),
    HealthFacility(
      name: "RSUD Dr. Soetomo",
      category: "Rumah Sakit",
      specialty: "Rujukan Utama & Terintegrasi",
      position: LatLng(-7.2676, 112.7583),
      phone: "031-5501011",
    ),
    HealthFacility(
      name: "Puskesmas Mulyorejo",
      category: "Puskesmas",
      specialty: "Layanan Primer Mulyorejo",
      position: LatLng(-7.2655, 112.7915),
      phone: "031-5947345",
    ),
    HealthFacility(
      name: "Puskesmas Gebang Putih",
      category: "Puskesmas",
      specialty: "Layanan Ibu & Anak Sukolilo",
      position: LatLng(-7.2835, 112.7972),
      phone: "031-5992015",
    ),
    HealthFacility(
      name: "RS Premier Surabaya",
      category: "Rumah Sakit",
      specialty: "Layanan Internasional",
      position: LatLng(-7.2912, 112.7754),
      phone: "031-5993211",
    ),
    HealthFacility(
      name: "RS Katolik St. Vincentius a Paulo (RKZ)",
      category: "Rumah Sakit",
      specialty: "Umum & Gawat Darurat",
      position: LatLng(-7.2895, 112.7382),
      phone: "031-5677562",
    ),
    HealthFacility(
      name: "Puskesmas Manyar Sabrangan",
      category: "Puskesmas",
      specialty: "Layanan Umum & Lansia",
      position: LatLng(-7.2801, 112.7725),
      phone: "031-5945864",
    ),
    HealthFacility(
      name: "Puskesmas Menur",
      category: "Puskesmas",
      specialty: "Puskesmas Rawat Inap",
      position: LatLng(-7.2842, 112.7634),
      phone: "031-5021240",
    ),
  ];

  @override
  void initState() {
    super.initState();
    _determinePosition();
  }

  /// 3. GEOLOKASI & STATE MANAGEMENT
  /// Mendapatkan lokasi real-time dan menggerakkan peta dengan mulus
  Future<void> _determinePosition() async {
    bool serviceEnabled;
    LocationPermission permission;

    serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) return;

    permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) return;
    }

    if (permission == LocationPermission.deniedForever) return;

    Position position = await Geolocator.getCurrentPosition();
    setState(() {
      _userPosition = LatLng(position.latitude, position.longitude);
    });

    _animateMapMove(_userPosition, 15.5);
  }

  /// MapController Animation: Membuat transisi gerak peta lebih halus
  void _animateMapMove(LatLng destLocation, double destZoom) {
    final latTween = Tween<double>(
      begin: _mapController.camera.center.latitude,
      end: destLocation.latitude,
    );
    final lngTween = Tween<double>(
      begin: _mapController.camera.center.longitude,
      end: destLocation.longitude,
    );
    final zoomTween = Tween<double>(
      begin: _mapController.camera.zoom,
      end: destZoom,
    );

    final controller = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );
    final animation = CurvedAnimation(
      parent: controller,
      curve: Curves.fastOutSlowIn,
    );

    controller.addListener(() {
      _mapController.move(
        LatLng(latTween.evaluate(animation), lngTween.evaluate(animation)),
        zoomTween.evaluate(animation),
      );
    });

    animation.addStatusListener((status) {
      if (status == AnimationStatus.completed)
        controller.dispose();
      else if (status == AnimationStatus.dismissed)
        controller.dispose();
    });

    controller.forward();
  }

  /// 4. LOGIKA FILTERING
  List<HealthFacility> get _filteredFacilities {
    return _facilities.where((f) {
      final matchesSearch =
          f.name.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          f.specialty.toLowerCase().contains(_searchQuery.toLowerCase());
      final matchesCategory =
          _selectedCategory == "Semua" || f.category == _selectedCategory;
      return matchesSearch && matchesCategory;
    }).toList();
  }

  /// 5. ADVANCED UI: INTERACTIVE BOTTOM SHEET
  void _showDetailSheet(HealthFacility facility) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
          boxShadow: [
            BoxShadow(color: Colors.black26, blurRadius: 20, spreadRadius: 5),
          ],
        ),
        padding: EdgeInsets.fromLTRB(25, 12, 25, 35),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 50,
                height: 6,
                decoration: BoxDecoration(
                  color: Colors.grey[300],
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
            SizedBox(height: 25),
            Row(
              children: [
                Container(
                  padding: EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: facility.category == "Rumah Sakit"
                        ? Colors.red[50]
                        : Colors.green[50],
                    borderRadius: BorderRadius.circular(15),
                  ),
                  child: Icon(
                    facility.category == "Rumah Sakit"
                        ? Icons.local_hospital_rounded
                        : Icons.medical_services_rounded,
                    color: facility.category == "Rumah Sakit"
                        ? Colors.red
                        : Colors.green,
                    size: 32,
                  ),
                ),
                SizedBox(width: 18),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        facility.name,
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                          letterSpacing: -0.8,
                        ),
                      ),
                      Text(
                        facility.category,
                        style: TextStyle(
                          color: Colors.blue[700],
                          fontWeight: FontWeight.w600,
                          fontSize: 14,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            Divider(height: 45, thickness: 1, color: Colors.grey[100]),
            _buildInfoRow(
              Icons.star_rounded,
              "Spesialisasi",
              facility.specialty,
            ),
            SizedBox(height: 18),
            _buildInfoRow(Icons.phone_rounded, "Telepon", facility.phone),
            SizedBox(height: 35),
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () {},
                    icon: Icon(Icons.directions_rounded),
                    label: Text(
                      "Rute Sekarang",
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.blue[600],
                      foregroundColor: Colors.white,
                      padding: EdgeInsets.symmetric(vertical: 18),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(18),
                      ),
                      elevation: 0,
                    ),
                  ),
                ),
                SizedBox(width: 15),
                Container(
                  decoration: BoxDecoration(
                    color: Colors.blue[50],
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: IconButton(
                    icon: Icon(Icons.call_rounded, color: Colors.blue[700]),
                    onPressed: () {},
                    padding: EdgeInsets.all(18),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoRow(IconData icon, String label, String value) {
    return Row(
      children: [
        Icon(icon, size: 24, color: Colors.blue[300]),
        SizedBox(width: 15),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                color: Colors.grey[500],
                fontWeight: FontWeight.w500,
              ),
            ),
            Text(
              value,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: Colors.black87,
              ),
            ),
          ],
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          /// 6. CORE MAP IMPLEMENTATION (OSM)
          FlutterMap(
            mapController: _mapController,
            options: MapOptions(
              initialCenter: _userPosition,
              initialZoom: 14.5,
              onTap: (_, __) => FocusScope.of(context).unfocus(),
            ),
            children: [
              TileLayer(
                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName:
                    'com.example.sig_kesehatan_its', // Mematuhi Tile Usage Policy
              ),
              MarkerLayer(
                markers: [
                  // Lokasi Saya Marker (Real-time)
                  Marker(
                    point: _userPosition,
                    width: 70,
                    height: 70,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        Container(
                          width: 25,
                          height: 25,
                          decoration: BoxDecoration(
                            color: Colors.blue.withOpacity(0.2),
                            shape: BoxShape.circle,
                          ),
                        ),
                        Container(
                          width: 12,
                          height: 12,
                          decoration: BoxDecoration(
                            color: Colors.blue,
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white, width: 2),
                          ),
                        ),
                      ],
                    ),
                  ),
                  // Custom Health Facility Markers
                  ..._filteredFacilities.map(
                    (facility) => Marker(
                      point: facility.position,
                      width: 55,
                      height: 55,
                      child: GestureDetector(
                        onTap: () {
                          _animateMapMove(facility.position, 16.0);
                          _showDetailSheet(facility);
                        },
                        child: _buildCustomMarker(facility),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),

          /// 7. FLOATING SEARCH BAR & FILTERS (GLASSMORPHISM)
          SafeArea(
            child: Column(
              children: [
                Padding(
                  padding: EdgeInsets.fromLTRB(20, 10, 20, 12),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(25),
                    child: BackdropFilter(
                      filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                      child: Container(
                        padding: EdgeInsets.symmetric(horizontal: 5),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.85),
                          borderRadius: BorderRadius.circular(25),
                          border: Border.all(
                            color: Colors.white.withOpacity(0.5),
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.05),
                              blurRadius: 20,
                              offset: Offset(0, 8),
                            ),
                          ],
                        ),
                        child: TextField(
                          onChanged: (val) =>
                              setState(() => _searchQuery = val),
                          decoration: InputDecoration(
                            hintText: "Cari RS atau Puskesmas di Surabaya...",
                            hintStyle: TextStyle(
                              color: Colors.grey[500],
                              fontSize: 15,
                            ),
                            prefixIcon: Icon(
                              Icons.search_rounded,
                              color: Colors.blue[600],
                            ),
                            border: InputBorder.none,
                            contentPadding: EdgeInsets.symmetric(vertical: 18),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  padding: EdgeInsets.symmetric(horizontal: 20),
                  child: Row(
                    children: ["Semua", "Rumah Sakit", "Puskesmas"].map((cat) {
                      bool isSelected = _selectedCategory == cat;
                      return Padding(
                        padding: EdgeInsets.only(right: 10),
                        child: ChoiceChip(
                          label: Text(cat),
                          selected: isSelected,
                          onSelected: (selected) =>
                              setState(() => _selectedCategory = cat),
                          selectedColor: Colors.blue[600],
                          labelStyle: TextStyle(
                            color: isSelected ? Colors.white : Colors.blue[700],
                            fontWeight: FontWeight.bold,
                          ),
                          backgroundColor: Colors.white.withOpacity(0.9),
                          elevation: 3,
                          shadowColor: Colors.black12,
                          side: BorderSide.none,
                          shape: StadiumBorder(),
                        ),
                      );
                    }).toList(),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _determinePosition,
        label: Text(
          "Lokasi Saya",
          style: TextStyle(fontWeight: FontWeight.bold, letterSpacing: -0.5),
        ),
        icon: Icon(Icons.gps_fixed_rounded),
        backgroundColor: Colors.white,
        foregroundColor: Colors.blue[700],
        elevation: 10,
      ),
    );
  }

  /// 8. CUSTOM MARKER BUILDER
  Widget _buildCustomMarker(HealthFacility facility) {
    bool isRS = facility.category == "Rumah Sakit";
    return Stack(
      alignment: Alignment.center,
      children: [
        // Efek Shadow Marker
        Positioned(
          bottom: 0,
          child: Container(
            width: 10,
            height: 4,
            decoration: BoxDecoration(
              boxShadow: [
                BoxShadow(
                  color: Colors.black26,
                  blurRadius: 8,
                  spreadRadius: 1,
                ),
              ],
            ),
          ),
        ),
        Icon(
          Icons.location_on_rounded,
          color: isRS ? Colors.red[600] : Colors.green[600],
          size: 50,
        ),
        Positioned(
          top: 10,
          child: Container(
            padding: EdgeInsets.all(2),
            decoration: BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
            ),
            child: Icon(
              isRS
                  ? Icons.local_hospital_rounded
                  : Icons.medical_services_rounded,
              color: isRS ? Colors.red : Colors.green,
              size: 16,
            ),
          ),
        ),
      ],
    );
  }
}

/** 
 * DOKUMENTASI EKSPLORASI MANDIRI:
 * 
 * 1. Etika Data OSM (Tile Usage Policy):
 *    - Kami menyertakan 'userAgentPackageName' agar server OSM dapat mengidentifikasi aplikasi kami.
 *    - Ini mencegah pemblokiran HTTP 403 karena dianggap sebagai bot/pencuri data.
 *    - Pengambilan tile dilakukan secara wajar tanpa 'bulk downloading'.
 * 
 * 2. Konfigurasi AndroidManifest (Keamanan):
 *    - Tanpa API Key: Karena menggunakan OSM, kita tidak perlu memasukkan kunci rahasia di AndroidManifest.xml.
 *    - Izin Lokasi: Memerlukan permission ACCESS_FINE_LOCATION untuk akurasi GPS yang tinggi.
 * 
 * 3. State Management & Animasi:
 *    - Logika peta (filtering) dipisahkan dari build widget untuk performa.
 *    - Menggunakan AnimationController untuk transisi pindah lokasi agar UX terasa premium (High-End).
 */
