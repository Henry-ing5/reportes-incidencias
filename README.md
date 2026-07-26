# Reportes de Incidencias

App Flutter para registrar incidencias con descripción y coordenadas GPS. Los reportes se guardan en el dispositivo y quedan disponibles en el historial aunque no haya internet.

Funciona en Android, iOS y web.

---

## Qué hace

- El usuario escribe una descripción y presiona "Obtener ubicación GPS"
- La app captura latitud y longitud con alta precisión
- El reporte se guarda localmente con fecha y hora
- El historial muestra todos los reportes anteriores ordenados del más reciente al más antiguo
- En pantallas anchas (tablet, web) el formulario y el historial se muestran en dos columnas; en móvil, en una sola columna con scroll

## Stack

- Flutter (SDK ^3.12.2) + Dart
- `geolocator` ^13.0.1
- `shared_preferences` ^2.3.2
- `flutter_launcher_icons` ^0.13.1

## Instalación

```bash
git clone https://github.com/Henry-ing5/reportes-incidencias.git
cd reportes-incidencias
flutter pub get
flutter run
```

Para correr en web:

```bash
flutter run -d chrome
```

## Permisos

La app pide permiso de ubicación en tiempo de ejecución. Si el usuario lo niega de forma permanente, tiene que activarlo desde la configuración del sistema; la app muestra un mensaje cuando eso pasa.

