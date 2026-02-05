import 'dart:io';
import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:image/image.dart' as img;
import 'package:gal/gal.dart';

late List<CameraDescription> cameras;

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  cameras = await availableCameras();
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
      debugShowCheckedModeBanner: false,
      home: CameraPage(),
    );
  }
}

class CameraPage extends StatefulWidget {
  const CameraPage({super.key});

  @override
  State<CameraPage> createState() => _CameraPageState();
}

class _CameraPageState extends State<CameraPage> {
  late CameraController _controller;
  int cameraIndex = 0;
  int selectedFilter = 0;

  List<String> filters = [
    "Normal",
    "Cool",
    "Warm",
    "BW",
    "Vintage",
    "Bright",
  ];

  @override
  void initState() {
    super.initState();
    _initCamera();
  }

  Future<void> _initCamera() async {
    _controller = CameraController(
      cameras[cameraIndex],
      ResolutionPreset.high,
    );

    await _controller.initialize();

    if (mounted) setState(() {});
  }

  Future<void> _switchCamera() async {
    cameraIndex = (cameraIndex + 1) % cameras.length;
    await _initCamera();
  }

  // =========================
  // Apply filter preview
  // =========================

  ColorFilter _getPreviewFilter() {
    switch (selectedFilter) {
      case 1:
        return const ColorFilter.matrix([
          0.9, 0, 0, 0, 0,
          0, 0.9, 0, 0, 0,
          0, 0, 1.2, 0, 0,
          0, 0, 0, 1, 0,
        ]);

      case 2:
        return const ColorFilter.matrix([
          1.2, 0, 0, 0, 0,
          0, 1, 0, 0, 0,
          0, 0, 0.9, 0, 0,
          0, 0, 0, 1, 0,
        ]);

      case 3:
        return const ColorFilter.matrix([
          0.2126, 0.7152, 0.0722, 0, 0,
          0.2126, 0.7152, 0.0722, 0, 0,
          0.2126, 0.7152, 0.0722, 0, 0,
          0, 0, 0, 1, 0,
        ]);

      case 4:
        return const ColorFilter.matrix([
          0.393, 0.769, 0.189, 0, 0,
          0.349, 0.686, 0.168, 0, 0,
          0.272, 0.534, 0.131, 0, 0,
          0, 0, 0, 1, 0,
        ]);

      case 5:
        return const ColorFilter.matrix([
          1.3, 0, 0, 0, 0,
          0, 1.3, 0, 0, 0,
          0, 0, 1.3, 0, 0,
          0, 0, 0, 1, 0,
        ]);

      default:
        return const ColorFilter.mode(
          Colors.transparent,
          BlendMode.multiply,
        );
    }
  }

  // =========================
  // Apply filter กับภาพจริง
  // =========================

Future<File> _applyFilterToImage(File file) async {
  final bytes = await file.readAsBytes();
  img.Image? image = img.decodeImage(bytes);

  if (image == null) return file;

  switch (selectedFilter) {
    case 1: // Cool
      for (var pixel in image) {
        pixel
          ..r = (pixel.r * 0.9).clamp(0, 255).toInt()
          ..b = (pixel.b * 1.2).clamp(0, 255).toInt();
      }
      break;

    case 2: // Warm
      for (var pixel in image) {
        pixel
          ..r = (pixel.r * 1.2).clamp(0, 255).toInt()
          ..b = (pixel.b * 0.9).clamp(0, 255).toInt();
      }
      break;

    case 3: // BW
      image = img.grayscale(image);
      break;

    case 4: // Vintage
      image = img.sepia(image);
      break;

    case 5: // Bright
      for (var pixel in image) {
        pixel
          ..r = (pixel.r + 30).clamp(0, 255).toInt()
          ..g = (pixel.g + 30).clamp(0, 255).toInt()
          ..b = (pixel.b + 30).clamp(0, 255).toInt();
      }
      break;
  }

  final newFile = File(file.path);
  await newFile.writeAsBytes(img.encodeJpg(image));

  return newFile;
}




  // =========================
  // ถ่ายภาพ
  // =========================

  Future<void> _takePicture() async {
    if (!_controller.value.isInitialized) return;

    final XFile photo = await _controller.takePicture();
    File file = File(photo.path);

    file = await _applyFilterToImage(file);
    await Gal.putImage(file.path);

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("บันทึกรูปแล้ว")),
      );
    }
  }

  // =========================
  // UI กล้อง
  // =========================

  Widget _buildCameraPreview() {
    if (!_controller.value.isInitialized) {
      return const Center(child: CircularProgressIndicator());
    }

    return ColorFiltered(
      colorFilter: _getPreviewFilter(),
      child: CameraPreview(_controller),
    );
  }

  Widget _buildFilterBar() {
    return Align(
      alignment: Alignment.bottomCenter,
      child: Container(
        height: 110,
        color: Colors.black.withOpacity(0.3),
        child: ListView.builder(
          scrollDirection: Axis.horizontal,
          itemCount: filters.length,
          itemBuilder: (context, index) {
            final isSelected = selectedFilter == index;

            return GestureDetector(
              onTap: () {
                setState(() => selectedFilter = index);
              },
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    CircleAvatar(
                      radius: isSelected ? 38 : 32,
                      backgroundColor:
                          isSelected ? Colors.yellow : Colors.white24,
                      child: Text(filters[index][0]),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      filters[index],
                      style: const TextStyle(color: Colors.white),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildShutter() {
    return Positioned(
      bottom: 130,
      left: 0,
      right: 0,
      child: Center(
        child: GestureDetector(
          onTap: _takePicture,
          child: Container(
            width: 75,
            height: 75,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white, width: 4),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSwitchCamera() {
    return Positioned(
      top: 50,
      right: 20,
      child: IconButton(
        onPressed: _switchCamera,
        icon: const Icon(Icons.flip_camera_ios,
            color: Colors.white, size: 30),
      ),
    );
  }

  // =========================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          _buildCameraPreview(),
          _buildSwitchCamera(),
          _buildShutter(),
          _buildFilterBar(),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }
}
