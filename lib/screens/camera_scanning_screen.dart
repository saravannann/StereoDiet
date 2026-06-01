import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/active_meal_provider.dart';
import '../providers/settings_provider.dart';
import '../services/food_analysis_service.dart';

class CameraScanningScreen extends ConsumerStatefulWidget {
  const CameraScanningScreen({super.key});

  @override
  ConsumerState<CameraScanningScreen> createState() => _CameraScanningScreenState();
}

class _CameraScanningScreenState extends ConsumerState<CameraScanningScreen> with WidgetsBindingObserver {
  List<CameraDescription> _cameras = [];
  CameraController? _cameraController;
  bool _isCameraInitialized = false;
  bool _isProcessing = false;
  XFile? _capturedImage; // Used to display frozen frame preview during network scan
  String? _initError;

  // Selected mock option index for emulation scans
  int _selectedMockMealIndex = 0;
  final List<Map<String, dynamic>> _mockCaptureMeals = [
    {
      'label': 'Spaghetti Carbonara',
      'icon': '🍝',
      'desc': 'Rich egg yolk, pecorino cheese, pancetta, and black pepper.',
      'weight': 350.0,
      'calories': 620.0
    },
    {
      'label': 'Grilled Chicken Salad',
      'icon': '🥗',
      'desc': 'Grilled chicken breast with mixed organic greens and vinaigrette.',
      'weight': 300.0,
      'calories': 340.0
    },
    {
      'label': 'Avocado Toast & Egg',
      'icon': '🥑',
      'desc': 'Sourdough toast topped with mashed avocado and a poached egg.',
      'weight': 220.0,
      'calories': 410.0
    },
    {
      'label': 'Salmon & Quinoa Platter',
      'icon': '🍣',
      'desc': 'Oven-baked Atlantic salmon served with green asparagus and red quinoa.',
      'weight': 400.0,
      'calories': 550.0
    },
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _initializeCamera();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _cameraController?.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final CameraController? controller = _cameraController;
    if (controller == null || !controller.value.isInitialized) return;

    if (state == AppLifecycleState.inactive) {
      controller.dispose();
      setState(() {
        _isCameraInitialized = false;
      });
    } else if (state == AppLifecycleState.resumed) {
      _initializeCamera();
    }
  }

  Future<void> _initializeCamera() async {
    try {
      _cameras = await availableCameras();
      if (_cameras.isEmpty) {
        setState(() {
          _initError = "No physical cameras detected on this device.";
        });
        return;
      }

      // Initialize the primary back camera
      final backCamera = _cameras.firstWhere(
        (cam) => cam.lensDirection == CameraLensDirection.back,
        orElse: () => _cameras.first,
      );

      final controller = CameraController(
        backCamera,
        ResolutionPreset.medium,
        enableAudio: false,
      );

      _cameraController = controller;

      await controller.initialize();
      if (mounted) {
        setState(() {
          _isCameraInitialized = true;
          _initError = null;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isCameraInitialized = false;
          _initError = "Camera hardware access denied or failed.";
        });
      }
    }
  }

  /// Triggers food scanning, reading bytes and prompting the AI service
  Future<void> _triggerScan({XFile? mockFile, String? mockFoodLabel}) async {
    if (_isProcessing) return;

    setState(() {
      _isProcessing = true;
    });

    final settings = ref.read(settingsProvider);
    final analysisService = ref.read(foodAnalysisServiceProvider);

    try {
      XFile? fileToAnalyze;

      if (_isCameraInitialized && _cameraController != null && mockFile == null) {
        // Real Shutter click
        final file = await _cameraController!.takePicture();
        setState(() {
          _capturedImage = file;
        });
        fileToAnalyze = file;
      } else {
        // Simulated Shutter click - create temporary valid 1x1 white pixel JPEG representation
        fileToAnalyze = mockFile ?? XFile.fromData(
          base64Decode('/9j/4AAQSkZJRgABAQEASABIAAD/2wBDAP//////////////////////////////////////////////////////////////////////////////////////wgALCAABAAEBAREA/8QAFBABAAAAAAAAAAAAAAAAAAAAAP/aAAgBAQABPxA='),
          name: 'mock_plate.jpg',
          mimeType: 'image/jpeg',
        );
      }

      // Trigger Gemini Service analysis
      await analysisService.analyzeFoodPlate(
        fileToAnalyze,
        customApiKey: settings.apiKey,
        forceSimulate: settings.useSimulator || mockFile != null,
        mockFoodLabel: mockFoodLabel,
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to process image: $e'),
          backgroundColor: Colors.redAccent,
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isProcessing = false;
          _capturedImage = null;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(settingsProvider);

    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        fit: StackFit.expand,
        children: [
          // Viewfinder layer
          if (_isCameraInitialized && _cameraController != null && !settings.useSimulator)
            _buildRealCameraViewfinder()
          else
            _buildSimulatedViewfinder(),

          // Frozen frame preview when scanning in progress
          if (_isProcessing && _capturedImage != null)
            Image.file(
              File(_capturedImage!.path),
              fit: BoxFit.cover,
            ),

          // Scanning / Loading overlay with blurring background
          if (_isProcessing) _buildScanningOverlay(),

          // Fullscreen close / back button
          Positioned(
            top: MediaQuery.of(context).padding.top + 16,
            left: 16,
            child: CircleAvatar(
              backgroundColor: Colors.black54,
              child: IconButton(
                icon: const Icon(Icons.arrow_back, color: Colors.white),
                onPressed: () => Navigator.maybePop(context),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRealCameraViewfinder() {
    return Stack(
      fit: StackFit.expand,
      children: [
        CameraPreview(_cameraController!),
        
        // Target scanning bracket overlays for visual aesthetic
        Center(
          child: Container(
            width: 250,
            height: 250,
            decoration: BoxDecoration(
              border: Border.all(color: Colors.green.withOpacity(0.8), width: 2),
              borderRadius: BorderRadius.circular(24),
            ),
          ),
        ),

        // Bottom triggers zone
        Positioned(
          bottom: 48,
          left: 0,
          right: 0,
          child: Center(
            child: _buildShutterButton(),
          ),
        ),

        // Text tip overlay
        const Positioned(
          top: 96,
          left: 24,
          right: 24,
          child: Center(
            child: Text(
              'Align your food plate within the green brackets',
              style: TextStyle(
                color: Colors.white70,
                fontSize: 14,
                fontWeight: FontWeight.bold,
                shadows: [Shadow(color: Colors.black, blurRadius: 4)],
              ),
              textAlign: TextAlign.center,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSimulatedViewfinder() {
    final selectedMeal = _mockCaptureMeals[_selectedMockMealIndex];

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: 60),
            
            // Simulator Mode Header Badge
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: Colors.amber.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: Colors.amber, width: 1),
                  ),
                  child: Row(
                    children: const [
                      Icon(Icons.terminal, color: Colors.amber, size: 16),
                      SizedBox(width: 8),
                      Text(
                        'SIMULATOR ACTIVE',
                        style: TextStyle(
                          color: Colors.amber,
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 1.2,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Main simulated plate preview box
            Expanded(
              child: Container(
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.06),
                  borderRadius: BorderRadius.circular(28),
                  border: Border.all(color: Colors.white12, width: 1.5),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(28),
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      // Camera Grid lines aesthetic
                      CustomPaint(
                        painter: GridLinesPainter(),
                        child: const SizedBox.expand(),
                      ),

                      // Large plate illustration/emoji matching the selection
                      Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            selectedMeal['icon'] as String,
                            style: const TextStyle(fontSize: 90),
                          ),
                          const SizedBox(height: 16),
                          Text(
                            selectedMeal['label'] as String,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 22,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 32.0),
                            child: Text(
                              selectedMeal['desc'] as String,
                              style: const TextStyle(
                                color: Colors.white54,
                                fontSize: 13,
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ),
                        ],
                      ),
                      
                      // Focus scanning target box
                      Container(
                        width: 260,
                        height: 260,
                        decoration: BoxDecoration(
                          border: Border.all(color: Colors.green.withOpacity(0.5), width: 1.5),
                          borderRadius: BorderRadius.circular(32),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 24),

            // Horizontal Mock Selector Carousel
            const Text(
              'Select Plate to Capture:',
              style: TextStyle(color: Colors.white70, fontSize: 13, fontWeight: FontWeight.bold),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 10),
            SizedBox(
              height: 70,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                itemCount: _mockCaptureMeals.length,
                itemBuilder: (context, index) {
                  final meal = _mockCaptureMeals[index];
                  final isSelected = index == _selectedMockMealIndex;
                  return GestureDetector(
                    onTap: () {
                      setState(() {
                        _selectedMockMealIndex = index;
                      });
                    },
                    child: Container(
                      width: 140,
                      margin: const EdgeInsets.only(right: 12),
                      decoration: BoxDecoration(
                        color: isSelected ? Colors.green.withOpacity(0.15) : Colors.white.withOpacity(0.04),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: isSelected ? Colors.green : Colors.white10,
                          width: isSelected ? 2.0 : 1.0,
                        ),
                      ),
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                      child: Row(
                        children: [
                          Text(meal['icon'] as String, style: const TextStyle(fontSize: 24)),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              meal['label'] as String,
                              style: TextStyle(
                                color: isSelected ? Colors.white : Colors.white70,
                                fontSize: 11,
                                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                              ),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 24),

            // Floating shutter triggers
            Center(
              child: _buildShutterButton(
                onMockTrigger: () {
                  _triggerScan(mockFoodLabel: selectedMeal['label'] as String);
                },
              ),
            ),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }

  Widget _buildShutterButton({VoidCallback? onMockTrigger}) {
    return GestureDetector(
      onTap: () {
        if (onMockTrigger != null) {
          // Simulator scan flow
          setState(() {
            _isProcessing = true;
          });
          // Add artificial delay before populating and triggering bottom sheet
          Future.delayed(const Duration(milliseconds: 1400), () {
            if (mounted) {
              setState(() {
                _isProcessing = false;
              });
              onMockTrigger();
            }
          });
        } else {
          // Camera scan flow
          _triggerScan();
        }
      },
      child: Container(
        height: 80,
        width: 80,
        decoration: BoxDecoration(
          color: Colors.transparent,
          shape: BoxShape.circle,
          border: Border.all(color: Colors.white, width: 4),
        ),
        padding: const EdgeInsets.all(6),
        child: Container(
          decoration: const BoxDecoration(
            color: Colors.green,
            shape: BoxShape.circle,
          ),
          child: const Icon(
            Icons.camera_alt,
            color: Colors.white,
            size: 28,
          ),
        ),
      ),
    );
  }

  Widget _buildScanningOverlay() {
    final settings = ref.watch(settingsProvider);
    return Container(
      color: Colors.black87,
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // Beautiful scanner glowing spinner
            const SizedBox(
              width: 72,
              height: 72,
              child: CircularProgressIndicator(
                color: Colors.green,
                strokeWidth: 5,
              ),
            ),
            const SizedBox(height: 28),
            Text(
              settings.useSimulator ? 'SIMULATING PLATE SCAN...' : 'ANALYZING FOOD VIA GEMINI AI...',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.bold,
                letterSpacing: 1.1,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Analyzing weight & calorie breakdowns...',
              style: TextStyle(
                color: Colors.white54,
                fontSize: 13,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class GridLinesPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withOpacity(0.1)
      ..strokeWidth = 1.0;

    // Draw horizontal guidelines
    canvas.drawLine(Offset(0, size.height / 3), Offset(size.width, size.height / 3), paint);
    canvas.drawLine(Offset(0, 2 * size.height / 3), Offset(size.width, 2 * size.height / 3), paint);

    // Draw vertical guidelines
    canvas.drawLine(Offset(size.width / 3, 0), Offset(size.width / 3, size.height), paint);
    canvas.drawLine(Offset(2 * size.width / 3, 0), Offset(2 * size.width / 3, size.height), paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
