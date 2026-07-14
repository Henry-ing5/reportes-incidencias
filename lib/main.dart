import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  runApp(const ReportApp());
}

// ─── Tokens de diseño ────────────────────────────────────────────────────────
class AppColors {
  static const background = Color(0xFFF6F7F9);
  static const surface = Color(0xFFFFFFFF);
  static const primary = Color(0xFF1A56DB);      // azul profundo
  static const primaryLight = Color(0xFFEBF0FF);
  static const accent = Color(0xFF0E9F6E);        // verde confirmación
  static const danger = Color(0xFFE02424);
  static const textPrimary = Color(0xFF111928);
  static const textSecondary = Color(0xFF6B7280);
  static const border = Color(0xFFE5E7EB);
  static const cardShadow = Color(0x0F1A1A2E);
}

// ─── App ─────────────────────────────────────────────────────────────────────
class ReportApp extends StatelessWidget {
  const ReportApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'App de Incidencias',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: AppColors.primary,
          brightness: Brightness.light,
        ),
        useMaterial3: true,
        fontFamily: 'Roboto',
        scaffoldBackgroundColor: AppColors.background,
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: AppColors.surface,
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: const BorderSide(color: AppColors.border),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: const BorderSide(color: AppColors.border),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: const BorderSide(color: AppColors.primary, width: 2),
          ),
          labelStyle: const TextStyle(color: AppColors.textSecondary, fontSize: 14),
        ),
      ),
      home: const ReportScreen(),
    );
  }
}

// ─── Screen ──────────────────────────────────────────────────────────────────
class ReportScreen extends StatefulWidget {
  const ReportScreen({super.key});

  @override
  State<ReportScreen> createState() => _ReportScreenState();
}

class _ReportScreenState extends State<ReportScreen> {
  final TextEditingController _descriptionController = TextEditingController();
  final TextEditingController _latController = TextEditingController();
  final TextEditingController _lonController = TextEditingController();

  List<Map<String, dynamic>> _reportsHistory = [];
  bool _isLoadingLocation = false;

  @override
  void initState() {
    super.initState();
    _loadReports();
  }

  // ── Geolocalización ────────────────────────────────────────────────────────
  Future<void> _getCurrentLocation() async {
    setState(() => _isLoadingLocation = true);

    bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      _showSnack('Los servicios de ubicación están desactivados.', isError: true);
      setState(() => _isLoadingLocation = false);
      return;
    }

    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        _showSnack('Permisos de ubicación denegados.', isError: true);
        setState(() => _isLoadingLocation = false);
        return;
      }
    }

    if (permission == LocationPermission.deniedForever) {
      _showSnack('Permisos de ubicación denegados permanentemente.', isError: true);
      setState(() => _isLoadingLocation = false);
      return;
    }

    try {
      Position position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(accuracy: LocationAccuracy.high),
      );
      if (!mounted) return;
      setState(() {
        _latController.text = position.latitude.toStringAsFixed(6);
        _lonController.text = position.longitude.toStringAsFixed(6);
        _isLoadingLocation = false;
      });
    } catch (e) {
      _showSnack('Error al obtener ubicación.', isError: true);
      setState(() => _isLoadingLocation = false);
    }
  }

  // ── Guardar ────────────────────────────────────────────────────────────────
  Future<void> _saveReport() async {
    if (_descriptionController.text.trim().isEmpty ||
        _latController.text.isEmpty) {
      _showSnack('Escribe una descripción y obtén la ubicación primero.',
          isError: true);
      return;
    }

    final prefs = await SharedPreferences.getInstance();

    final newReport = {
      'description': _descriptionController.text.trim(),
      'latitude': _latController.text,
      'longitude': _lonController.text,
      'timestamp': DateTime.now().toIso8601String(),
    };

    _reportsHistory.insert(0, newReport);

    List<String> stringReports =
        _reportsHistory.map((r) => jsonEncode(r)).toList();
    await prefs.setStringList('saved_reports', stringReports);

    setState(() {
      _descriptionController.clear();
      _latController.clear();
      _lonController.clear();
    });

    _showSnack('Incidencia registrada.', isError: false);
  }

  // ── Cargar ─────────────────────────────────────────────────────────────────
  Future<void> _loadReports() async {
    final prefs = await SharedPreferences.getInstance();
    List<String>? stringReports = prefs.getStringList('saved_reports');
    if (stringReports != null) {
      setState(() {
        _reportsHistory = stringReports
            .map((item) => jsonDecode(item) as Map<String, dynamic>)
            .toList();
      });
    }
  }

  // ── Snackbar ───────────────────────────────────────────────────────────────
  void _showSnack(String message, {required bool isError}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(
              isError ? Icons.error_outline : Icons.check_circle_outline,
              color: Colors.white,
              size: 18,
            ),
            const SizedBox(width: 8),
            Expanded(child: Text(message)),
          ],
        ),
        backgroundColor: isError ? AppColors.danger : AppColors.accent,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        margin: const EdgeInsets.all(16),
      ),
    );
  }

  // ── Fecha legible ──────────────────────────────────────────────────────────
  String _formatDate(String iso) {
    try {
      final dt = DateTime.parse(iso).toLocal();
      final months = [
        '', 'ene', 'feb', 'mar', 'abr', 'may', 'jun',
        'jul', 'ago', 'sep', 'oct', 'nov', 'dic'
      ];
      return '${dt.day} ${months[dt.month]} ${dt.year}  '
          '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
    } catch (_) {
      return iso;
    }
  }

  // ── UI ─────────────────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final isWide = screenWidth >= 800;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: _buildAppBar(),
      body: isWide ? _buildWideLayout() : _buildMobileLayout(),
    );
  }

  // Web/tablet: dos columnas con su propio scroll independiente
  Widget _buildWideLayout() {
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1200),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 24),
          // IntrinsicHeight haría explotar el rendimiento con listas largas,
          // así que usamos un Row que ocupa toda la altura disponible del Scaffold.
          child: LayoutBuilder(
            builder: (context, constraints) {
              final height = MediaQuery.of(context).size.height -
                  kToolbarHeight -
                  MediaQuery.of(context).padding.top -
                  48; // padding vertical
              return SizedBox(
                height: height,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Formulario (columna izquierda) — scrolleable por si acaso
                    Expanded(
                      flex: 5,
                      child: SingleChildScrollView(
                        child: _buildFormPanel(),
                      ),
                    ),
                    const SizedBox(width: 24),
                    // Historial (columna derecha) — scroll independiente
                    Expanded(
                      flex: 6,
                      child: _buildHistoryPanelWide(),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  // Móvil: un solo CustomScrollView que une formulario + historial
  Widget _buildMobileLayout() {
    return CustomScrollView(
      slivers: [
        // Padding superior + formulario como bloque fijo
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 20, 16, 0),
            child: _buildFormPanel(),
          ),
        ),

        // Encabezado del historial
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 24, 16, 12),
            child: Row(
              children: [
                const Icon(Icons.history_rounded,
                    color: AppColors.primary, size: 20),
                const SizedBox(width: 8),
                const Text(
                  'Historial',
                  style: TextStyle(
                    color: AppColors.textPrimary,
                    fontWeight: FontWeight.w700,
                    fontSize: 16,
                  ),
                ),
                const Spacer(),
                if (_reportsHistory.isNotEmpty)
                  Text(
                    '${_reportsHistory.length} reportes',
                    style: const TextStyle(
                        color: AppColors.textSecondary, fontSize: 12),
                  ),
              ],
            ),
          ),
        ),

        // Lista de reportes o estado vacío
        if (_reportsHistory.isEmpty)
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Container(
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.border),
                ),
                child: _EmptyState(),
              ),
            ),
          )
        else
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
            sliver: SliverList.separated(
              itemCount: _reportsHistory.length,
              separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemBuilder: (context, index) {
                final r = _reportsHistory[index];
                return _ReportCard(
                  description: r['description'],
                  latitude: r['latitude'],
                  longitude: r['longitude'],
                  timestamp: _formatDate(r['timestamp'] ?? ''),
                  index: _reportsHistory.length - index,
                );
              },
            ),
          ),

        // Espacio al fondo para que el último card no quede pegado
        const SliverToBoxAdapter(child: SizedBox(height: 16)),
      ],
    );
  }

  PreferredSizeWidget _buildAppBar() {
    return AppBar(
      backgroundColor: AppColors.surface,
      elevation: 0,
      surfaceTintColor: Colors.transparent,
      bottom: PreferredSize(
        preferredSize: const Size.fromHeight(1),
        child: Container(height: 1, color: AppColors.border),
      ),
      titleSpacing: 20,
      title: Row(
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: AppColors.primary,
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Icon(Icons.report_rounded, color: Colors.white, size: 18),
          ),
          const SizedBox(width: 10),
          const Text(
            'Registro de Incidencias',
            style: TextStyle(
              color: AppColors.textPrimary,
              fontWeight: FontWeight.w700,
              fontSize: 18,
            ),
          ),
        ],
      ),
      actions: [
        Padding(
          padding: const EdgeInsets.only(right: 16),
          child: Chip(
            label: Text(
              '${_reportsHistory.length} reportes',
              style: const TextStyle(
                  color: AppColors.primary,
                  fontSize: 12,
                  fontWeight: FontWeight.w600),
            ),
            backgroundColor: AppColors.primaryLight,
            padding: EdgeInsets.zero,
            side: BorderSide.none,
          ),
        ),
      ],
    );
  }

  // ── Panel del formulario ───────────────────────────────────────────────────
  Widget _buildFormPanel() {
    return _Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _SectionHeader(
            icon: Icons.edit_note_rounded,
            title: 'Nueva incidencia',
          ),
          const SizedBox(height: 20),

          // Descripción
          const _FieldLabel('Descripción'),
          const SizedBox(height: 6),
          TextField(
            controller: _descriptionController,
            maxLines: 4,
            decoration: const InputDecoration(
              hintText: 'Describe la incidencia…',
              hintStyle: TextStyle(color: AppColors.textSecondary, fontSize: 13),
            ),
          ),
          const SizedBox(height: 20),

          // Botón GPS
          const _FieldLabel('Ubicación'),
          const SizedBox(height: 6),
          _GpsButton(
            isLoading: _isLoadingLocation,
            hasLocation: _latController.text.isNotEmpty,
            onTap: _getCurrentLocation,
          ),
          const SizedBox(height: 12),

          // Campos lat/lon
          Row(
            children: [
              Expanded(
                child: _ReadOnlyField(
                  controller: _latController,
                  label: 'Latitud',
                  icon: Icons.south_rounded,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _ReadOnlyField(
                  controller: _lonController,
                  label: 'Longitud',
                  icon: Icons.east_rounded,
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),

          // Botón guardar
          SizedBox(
            height: 48,
            child: ElevatedButton.icon(
              onPressed: _saveReport,
              icon: const Icon(Icons.save_alt_rounded, size: 18),
              label: const Text(
                'Guardar reporte',
                style: TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10)),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ── Panel del historial (solo web/tablet, columna derecha) ────────────────
  Widget _buildHistoryPanelWide() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Encabezado fuera del scroll
        Container(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            children: [
              const Icon(Icons.history_rounded,
                  color: AppColors.primary, size: 20),
              const SizedBox(width: 8),
              const Text(
                'Historial',
                style: TextStyle(
                  color: AppColors.textPrimary,
                  fontWeight: FontWeight.w700,
                  fontSize: 16,
                ),
              ),
              const Spacer(),
              if (_reportsHistory.isNotEmpty)
                Text(
                  '${_reportsHistory.length} reportes',
                  style: const TextStyle(
                      color: AppColors.textSecondary, fontSize: 12),
                ),
            ],
          ),
        ),
        // Lista con scroll propio
        Expanded(
          child: Container(
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius:
                  const BorderRadius.vertical(bottom: Radius.circular(16)),
              border: Border(
                left: BorderSide(color: AppColors.border),
                right: BorderSide(color: AppColors.border),
                bottom: BorderSide(color: AppColors.border),
              ),
            ),
            child: _reportsHistory.isEmpty
                ? _EmptyState()
                : ListView.separated(
                    padding: const EdgeInsets.all(16),
                    itemCount: _reportsHistory.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      final r = _reportsHistory[index];
                      return _ReportCard(
                        description: r['description'],
                        latitude: r['latitude'],
                        longitude: r['longitude'],
                        timestamp: _formatDate(r['timestamp'] ?? ''),
                        index: _reportsHistory.length - index,
                      );
                    },
                  ),
          ),
        ),
      ],
    );
  }

  @override
  void dispose() {
    _descriptionController.dispose();
    _latController.dispose();
    _lonController.dispose();
    super.dispose();
  }
}

// ─── Widgets auxiliares ───────────────────────────────────────────────────────

class _Card extends StatelessWidget {
  final Widget child;
  const _Card({required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
        boxShadow: const [
          BoxShadow(
            color: AppColors.cardShadow,
            blurRadius: 12,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: child,
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final IconData icon;
  final String title;
  const _SectionHeader({required this.icon, required this.title});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, color: AppColors.primary, size: 20),
        const SizedBox(width: 8),
        Text(
          title,
          style: const TextStyle(
            color: AppColors.textPrimary,
            fontWeight: FontWeight.w700,
            fontSize: 16,
          ),
        ),
      ],
    );
  }
}

class _FieldLabel extends StatelessWidget {
  final String text;
  const _FieldLabel(this.text);

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(
        color: AppColors.textPrimary,
        fontWeight: FontWeight.w600,
        fontSize: 13,
      ),
    );
  }
}

class _GpsButton extends StatelessWidget {
  final bool isLoading;
  final bool hasLocation;
  final VoidCallback onTap;
  const _GpsButton(
      {required this.isLoading,
      required this.hasLocation,
      required this.onTap});

  @override
  Widget build(BuildContext context) {
    return OutlinedButton.icon(
      onPressed: isLoading ? null : onTap,
      icon: isLoading
          ? const SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(
                  strokeWidth: 2, color: AppColors.primary))
          : Icon(
              hasLocation ? Icons.gps_fixed : Icons.gps_not_fixed,
              size: 18,
              color: hasLocation ? AppColors.accent : AppColors.primary,
            ),
      label: Text(
        isLoading
            ? 'Obteniendo ubicación…'
            : hasLocation
                ? 'Ubicación obtenida'
                : 'Obtener ubicación GPS',
        style: TextStyle(
          fontWeight: FontWeight.w600,
          fontSize: 14,
          color: hasLocation ? AppColors.accent : AppColors.primary,
        ),
      ),
      style: OutlinedButton.styleFrom(
        minimumSize: const Size.fromHeight(44),
        side: BorderSide(
          color: hasLocation ? AppColors.accent : AppColors.primary,
          width: 1.5,
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        backgroundColor:
            hasLocation ? const Color(0xFFECFDF5) : AppColors.primaryLight,
      ),
    );
  }
}

class _ReadOnlyField extends StatelessWidget {
  final TextEditingController controller;
  final String label;
  final IconData icon;
  const _ReadOnlyField(
      {required this.controller, required this.label, required this.icon});

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      readOnly: true,
      style: const TextStyle(
          fontFamily: 'monospace',
          fontSize: 13,
          color: AppColors.textSecondary),
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon, size: 16, color: AppColors.textSecondary),
        filled: true,
        fillColor: AppColors.background,
      ),
    );
  }
}

class _ReportCard extends StatelessWidget {
  final String description;
  final String latitude;
  final String longitude;
  final String timestamp;
  final int index;
  const _ReportCard({
    required this.description,
    required this.latitude,
    required this.longitude,
    required this.timestamp,
    required this.index,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: AppColors.primaryLight,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  '#$index',
                  style: const TextStyle(
                    color: AppColors.primary,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  timestamp,
                  style: const TextStyle(
                      color: AppColors.textSecondary, fontSize: 11),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            description,
            style: const TextStyle(
              color: AppColors.textPrimary,
              fontWeight: FontWeight.w500,
              fontSize: 14,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              const Icon(Icons.location_on_rounded,
                  size: 14, color: AppColors.textSecondary),
              const SizedBox(width: 4),
              Text(
                '$latitude, $longitude',
                style: const TextStyle(
                  fontFamily: 'monospace',
                  fontSize: 12,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 40),
      child: Column(
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: AppColors.primaryLight,
              borderRadius: BorderRadius.circular(16),
            ),
            child: const Icon(Icons.inbox_rounded,
                color: AppColors.primary, size: 28),
          ),
          const SizedBox(height: 12),
          const Text(
            'Sin incidencias registradas',
            style: TextStyle(
                color: AppColors.textPrimary,
                fontWeight: FontWeight.w600,
                fontSize: 14),
          ),
          const SizedBox(height: 4),
          const Text(
            'Los reportes que guardes aparecerán aquí.',
            style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}