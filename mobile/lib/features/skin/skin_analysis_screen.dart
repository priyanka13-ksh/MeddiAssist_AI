import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import 'package:url_launcher/url_launcher.dart';

import '../../core/routes/app_routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/camera_permission_helper.dart';
import '../../core/utils/pdf_downloader.dart';
import '../../core/widgets/risk_badge.dart';
import '../../providers/profile_provider.dart';
import '../../services/report_api_service.dart';
import '../../services/skin_api_service.dart';
import '../security/security_screen.dart';

class SkinAnalysisScreen extends StatefulWidget {
  const SkinAnalysisScreen({super.key});

  @override
  State<SkinAnalysisScreen> createState() => _SkinAnalysisScreenState();
}

class _SkinAnalysisScreenState extends State<SkinAnalysisScreen> {
  final ImagePicker _picker = ImagePicker();
  final SkinApiService _apiService = SkinApiService();

  XFile? _image;
  Uint8List? _imageBytes;

  bool _isAnalyzing = false;
  String? _errorMessage;

  Future<void> _pickImage(ImageSource source) async {
    try {
      final XFile? pickedImage = await _picker.pickImage(
        source: source,
        preferredCameraDevice: source == ImageSource.camera ? CameraDevice.rear : CameraDevice.front,
        imageQuality: 90,
      );

      if (pickedImage == null) {
        return;
      }

      // Read image bytes.
      // This works on Flutter Web as well as mobile/desktop.
      final Uint8List bytes = await pickedImage.readAsBytes();

      if (!mounted) {
        return;
      }

      setState(() {
        _image = pickedImage;
        _imageBytes = bytes;
        _errorMessage = null;
      });
    } catch (e) {
      if (!mounted) {
        return;
      }

      setState(() {
        _errorMessage = 'Unable to select image.';
      });
    }
  }

  Future<void> _analyzeImage() async {
    if (_image == null) {
      return;
    }

    setState(() {
      _isAnalyzing = true;
      _errorMessage = null;
    });

    try {
      final result = await _apiService.analyzeSkin(
        _image!,
        profileId: int.tryParse(context.read<ProfileProvider>().activeProfileId ?? ''),
      );

      if (!mounted) {
        return;
      }

      setState(() {
        _isAnalyzing = false;
      });

      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => SkinResultScreen(
            result: result,
            imageBytes: _imageBytes!,
          ),
        ),
      );
    } catch (e) {
      if (!mounted) {
        return;
      }

      setState(() {
        _isAnalyzing = false;
        _errorMessage = e.toString().replaceFirst(
              'Exception: ',
              '',
            );
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Skin Lesion Analysis'),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: Image.asset(
                'assets/images/skin_screening_banner.png',
                height: 140,
                width: double.infinity,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => const SizedBox.shrink(),
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'Skin Lesion Image Analysis',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 10),
            const Text(
              'Upload a skin lesion image and our AI model will analyze it for one of the supported skin-lesion classes.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 15,
                color: Colors.grey,
              ),
            ),
            const SizedBox(height: 24),
            // IMAGE PREVIEW
            Container(
              height: 280,
              width: double.infinity,
              decoration: BoxDecoration(
                color: Colors.grey.shade100,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: Colors.grey.shade300,
                ),
              ),
              child: _imageBytes == null
                  ? const Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.image_outlined,
                            size: 70,
                            color: Colors.grey,
                          ),
                          SizedBox(height: 12),
                          Text(
                            'No image selected',
                            style: TextStyle(
                              color: Colors.grey,
                              fontSize: 16,
                            ),
                          ),
                        ],
                      ),
                    )
                  : ClipRRect(
                      borderRadius: BorderRadius.circular(16),
                      child: Image.memory(
                        _imageBytes!,
                        fit: BoxFit.contain,
                      ),
                    ),
            ),
            const SizedBox(height: 20),
            // GALLERY + CAMERA
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _isAnalyzing
                        ? null
                        : () => _pickImage(ImageSource.gallery),
                    icon: const Icon(
                      Icons.photo_library_outlined,
                    ),
                    label: const Text('Gallery'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _isAnalyzing
                        ? null
                        : () => CameraPermissionHelper.requestAndPick(
                              context: context,
                              source: ImageSource.camera,
                              onPermissionGranted: () => _pickImage(ImageSource.camera),
                            ),
                    icon: const Icon(
                      Icons.camera_alt_outlined,
                      color: AppColors.primary,
                    ),
                    label: const Text(
                      'Camera',
                      style: TextStyle(
                        color: AppColors.primary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(
                        color: AppColors.primary,
                        width: 1.5,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(30),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            // ANALYZE BUTTON
            SizedBox(
              height: 52,
              child: ElevatedButton.icon(
                onPressed:
                    (_image == null || _isAnalyzing)
                        ? null
                        : _analyzeImage,
                icon: _isAnalyzing
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(
                        Icons.auto_awesome,
                      ),
                label: Text(
                  _isAnalyzing
                      ? 'Analyzing...'
                      : 'Analyze Skin Lesion',
                ),
              ),
            ),
            const SizedBox(height: 20),
            // ERROR MESSAGE
            if (_errorMessage != null)
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.red.shade50,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: Colors.red.shade200,
                  ),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.error_outline,
                      color: Colors.red.shade700,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        _errorMessage!,
                        style: TextStyle(
                          color: Colors.red.shade700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            const SizedBox(height: 24),
            // DISCLAIMER
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.orange.shade50,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: Colors.orange.shade200,
                ),
              ),
              child: const Text(
                'Important: This is an AI-assisted skin lesion screening result for educational and informational purposes only. It is not a medical diagnosis and should not replace evaluation by a qualified healthcare professional.',
                style: TextStyle(
                  fontSize: 13,
                  height: 1.4,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ============================================================
// SKIN RESULT SCREEN
// ============================================================

class SkinResultScreen extends StatelessWidget {
  final Map<String, dynamic> result;
  final Uint8List imageBytes;

  const SkinResultScreen({
    super.key,
    required this.result,
    required this.imageBytes,
  });

  String _formatClass(String value) {
    switch (value.toLowerCase()) {
      case 'akiec':
        return 'Actinic Keratoses / Intraepithelial Carcinoma';
      case 'bcc':
        return 'Basal Cell Carcinoma';
      case 'bkl':
        return 'Benign Keratosis-like Lesion';
      case 'df':
        return 'Dermatofibroma';
      case 'mel':
        return 'Melanoma';
      case 'nv':
        return 'Melanocytic Nevus';
      case 'vasc':
        return 'Vascular Lesion';
      default:
        return value;
    }
  }

  String _computeRiskLevel(String pred, double conf) {
    final rawRisk = result['risk_level'] ?? result['risk'];
    if (rawRisk != null && rawRisk.toString().trim().isNotEmpty) {
      return rawRisk.toString().toUpperCase();
    }
    final p = pred.toLowerCase().trim();
    if (p == 'mel' || p.contains('melanoma')) return 'HIGH';
    if (p == 'bcc' || p.contains('basal cell')) return conf >= 0.75 ? 'HIGH' : 'MODERATE';
    if (p == 'akiec' || p.contains('actinic')) return 'MODERATE';
    return 'LOW';
  }

  Future<void> _call108(BuildContext context) async {
    final uri = Uri(scheme: 'tel', path: '108');
    try {
      final canCall = await canLaunchUrl(uri);
      if (canCall) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      } else {
        if (!context.mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Unable to open phone dialer.')),
        );
      }
    } catch (_) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Unable to start the call to 108.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final prediction = result['prediction']?.toString() ?? 'Unknown';
    final confidenceValue = result['confidence'];

    double confidence = 0.0;
    if (confidenceValue is num) {
      confidence = confidenceValue.toDouble();
    } else {
      confidence = double.tryParse(confidenceValue?.toString() ?? '') ?? 0.0;
    }

    final confidencePercent = confidence * 100;
    final riskLevel = _computeRiskLevel(prediction, confidence);
    final isHighRisk = riskLevel == 'HIGH' || riskLevel == 'EMERGENCY';

    return Scaffold(
      appBar: AppBar(
        title: const Text('Skin Analysis Result'),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            // ------------------------------------------------
            // EMERGENCY CARD (ON HIGH RISK / EMERGENCY)
            // ------------------------------------------------
            if (isHighRisk) ...[
              EmergencyCard(
                message:
                    'High clinical risk detected for this skin lesion. Please consult a dermatologist or physician immediately, or contact emergency care if experiencing acute complications.',
                onCallPressed: () => _call108(context),
                onFindCarePressed: () {
                  Navigator.of(context).pushNamed(AppRoutes.emergency);
                },
              ),
              const SizedBox(height: 20),
            ],

            // IMAGE
            ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: Image.memory(
                imageBytes,
                height: 260,
                fit: BoxFit.contain,
              ),
            ),
            const SizedBox(height: 24),
            const Text(
              'AI Analysis Result',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 20),
            // RESULT CARD
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.teal.shade50,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: Colors.teal.shade200,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Predicted Class',
                              style: TextStyle(
                                fontSize: 14,
                                color: Colors.grey,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              _formatClass(prediction),
                              style: const TextStyle(
                                fontSize: 21,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          const Text(
                            'Risk',
                            style: TextStyle(
                              fontSize: 14,
                              color: Colors.grey,
                            ),
                          ),
                          const SizedBox(height: 8),
                          RiskBadge(level: riskLevel),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  const Text(
                    'Model Confidence',
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.grey,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '${confidencePercent.toStringAsFixed(2)}%',
                    style: const TextStyle(
                      fontSize: 21,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 10),
                  LinearProgressIndicator(
                    value: confidence.clamp(0.0, 1.0),
                    minHeight: 8,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            // DISCLAIMER
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.orange.shade50,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: Colors.orange.shade200,
                ),
              ),
              child: const Text(
                'This result is generated by an AI model trained on the HAM10000 skin-lesion dataset. It is intended for educational and informational screening only and is not a medical diagnosis.',
                style: TextStyle(
                  fontSize: 13,
                  height: 1.5,
                ),
              ),
            ),
            const SizedBox(height: 24),
            SizedBox(
              height: 50,
              child: ElevatedButton(
                onPressed: () {
                  Navigator.of(context).pop();
                },
                child: const Text(
                  'Analyze Another Image',
                ),
              ),
            ),
            const SizedBox(height: 12),
            _SkinReportButton(result: result),
          ],
        ),
      ),
    );
  }
}

class _SkinReportButton extends StatefulWidget {
  final Map<String, dynamic> result;

  const _SkinReportButton({required this.result});

  @override
  State<_SkinReportButton> createState() => _SkinReportButtonState();
}

class _SkinReportButtonState extends State<_SkinReportButton> {
  bool _creating = false;

  Future<void> _createReport() async {
    final unlocked = await SecurityScreen.verifyPinIfRequired(context);
    if (!unlocked) return;

    setState(() => _creating = true);
    try {
      final profileId = int.tryParse(context.read<ProfileProvider>().activeProfileId ?? '');
      final analysisId = widget.result['id'] is int ? widget.result['id'] as int : null;

      final report = await ReportApiService().createReport(
        type: 'Image',
        title: 'Skin Lesion Analysis Report',
        imageAnalysisId: analysisId,
        profileId: profileId,
      );

      final bytes = await ReportApiService().downloadReportBytes(report.id);
      if (!mounted) return;

      await PdfDownloader.downloadPdfBytes(
        bytes: bytes,
        filename: report.title.replaceAll(' ', '_'),
        title: report.title,
      );

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('AI Medical Report "${report.title}" created & downloaded! 📄'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString().replaceFirst('Exception: ', '')),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) setState(() => _creating = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 50,
      child: OutlinedButton.icon(
        onPressed: _creating ? null : _createReport,
        icon: _creating
            ? const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : const Icon(Icons.description_outlined, color: AppColors.primary),
        label: Text(
          _creating ? 'Generating Report...' : 'Create AI Medical Report',
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
        ),
        style: OutlinedButton.styleFrom(
          side: const BorderSide(color: AppColors.primary, width: 1.5),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      ),
    );
  }
}