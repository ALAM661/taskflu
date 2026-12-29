import 'package:image/image.dart' as img;
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;

import 'dart:async';
import 'dart:convert';

import 'package:camera/camera.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/network/api_client.dart';
import '../dashboard/dashboard_screen.dart';
import 'services/auth_service.dart';
import 'services/face_auth_service.dart';
import 'frame_cleanup_stub.dart' if (dart.library.io) 'frame_cleanup_io.dart';
import 'preview_tint_stub.dart'
    if (dart.library.js_interop) 'preview_tint_web.dart';

enum FaceCapturePurpose { enroll, verify }

class FaceCaptureScreen extends StatefulWidget {
  const FaceCaptureScreen({super.key, required this.purpose, this.email});

  final FaceCapturePurpose purpose;
  final String? email;

  @override
  State<FaceCaptureScreen> createState() => _FaceCaptureScreenState();
}

class _FaceCaptureScreenState extends State<FaceCaptureScreen> {
  static const _navy = Color(0xFF082B65);
  static const _blue = Color(0xFF1459B8);
  static const _verifyTargetFrames = 12;
  static const _maxVerifyFrames = 15;
  CameraController? _controller;
  bool _cameraReady = false;
  bool _cameraBusy = false;
  bool _capturing = false;
  bool _isAnalyzing = false;
  bool _detected = false;
  bool _cancelled = false;
  double _progress = 0;
  String _instruction = 'Positionnez votre visage dans l’ovale.';
  String? _resultMessage;
  bool? _resultSucceeded;

  bool get _isEnrollment => widget.purpose == FaceCapturePurpose.enroll;

  @override
  void initState() {
    super.initState();
    _initializeCamera();
  }

  Future<void> _initializeCamera() async {
    if (_cameraBusy) return;
    setState(() {
      _cameraBusy = true;
      _cameraReady = false;
      _resultMessage = null;
      _resultSucceeded = null;
    });

    try {
      final cameras = await availableCameras();
      if (cameras.isEmpty) throw StateError('Aucune caméra disponible.');

      final frontCameras = cameras
          .where((camera) => camera.lensDirection == CameraLensDirection.front)
          .toList();
      final camera = frontCameras.isNotEmpty
          ? frontCameras.first
          : cameras.first;
      final controller = CameraController(
        camera,
        ResolutionPreset.medium,
        enableAudio: false,
        imageFormatGroup: !kIsWeb && defaultTargetPlatform == TargetPlatform.iOS
            ? ImageFormatGroup.bgra8888
            : null,
      );
      await controller.initialize();

      if (!mounted || _cancelled) {
        await controller.dispose();
        return;
      }

      _controller = controller;
      setState(() => _cameraReady = true);
      // Laisse le HtmlElementView de camera_web créer et attacher son <video>
      // avant de démarrer la capture et d’appliquer le filtre d’aperçu.
      if (kIsWeb) {
        await Future<void>.delayed(const Duration(milliseconds: 300));
      }
      if (!mounted || !identical(_controller, controller)) return;
      setNaturalPreviewTint(true);
      if (_isEnrollment) {
        unawaited(_previewDetectionLoop(controller));
      } else {
        // Login: la vérification démarre dès que l’aperçu caméra est prêt.
        unawaited(_runSequence());
      }
    } catch (error) {
      if (mounted) {
        setState(() {
          _resultSucceeded = false;
          _resultMessage = _cameraError(error);
        });
      }
    } finally {
      if (mounted) setState(() => _cameraBusy = false);
    }
  }

  String _cameraError(Object error) {
    if (error is CameraException) {
      if (error.code.toLowerCase().contains('denied')) {
        return 'L’accès à la caméra est refusé. Autorisez la caméra dans les réglages du navigateur ou de l’appareil.';
      }
      return 'La caméra ne peut pas être démarrée. Vérifiez qu’elle est disponible puis réessayez.';
    }
    return 'Impossible d’ouvrir la caméra. Vérifiez les autorisations puis réessayez.';
  }

  Future<String?> _captureOriginalFrame(CameraController controller) async {
    if (!controller.value.isInitialized || controller.value.isTakingPicture) {
      return null;
    }

    final captureTimer = Stopwatch()..start();
    final photo = await controller.takePicture();
    debugPrint('FACE_CAMERA_CAPTURE_MS=${captureTimer.elapsedMilliseconds}');
    try {
      // Capture originale issue du capteur : le filtre teint naturel ne porte
      // que sur CameraPreview et n’est jamais appliqué à ces octets.
      return base64Encode(await photo.readAsBytes());
    } finally {
      // Le plugin utilise un fichier temporaire sur mobile. Le supprimer dès
      // lecture empêche toute conservation locale de photos biométriques.
      try {
        await deleteCapturedImage(photo);
      } catch (_) {}
    }
  }

  Future<void> _previewDetectionLoop(CameraController controller) async {
    while (mounted && identical(_controller, controller)) {
      // HtmlElementView may attach the <video> element just after the first
      // Flutter frame, so reapply the display-only CSS tint as it appears.
      setNaturalPreviewTint(true);
      if (!_capturing && controller.value.isInitialized) {
        try {
          final frame = await _captureOriginalFrame(controller);
          if (frame != null) {
            final result = await FaceAuthService.instance.detect(frame);
            if (mounted && identical(_controller, controller)) {
              setState(() => _detected = result['detected'] == true);
            }
          }
        } catch (_) {
          if (mounted && identical(_controller, controller)) {
            setState(() => _detected = false);
          }
        }
      }

      await Future<void>.delayed(const Duration(milliseconds: 1200));
    }
  }

  Future<void> _detectFirstFrame(String frame) async {
    try {
      final result = await FaceAuthService.instance.detect(frame);
      if (mounted && !_cancelled) {
        setState(() => _detected = result['detected'] == true);
      }
    } catch (_) {
      // La détection d’aperçu ne bloque jamais la vérification complète.
    }
  }

  Future<void> _runSequence() async {
    final controller = _controller;
    if (controller == null || !controller.value.isInitialized || _capturing) {
      return;
    }
    if (!_isEnrollment && (widget.email?.trim().isEmpty ?? true)) {
      setState(() {
        _resultSucceeded = false;
        _resultMessage = 'Saisissez l’adresse e-mail du compte à vérifier.';
      });
      return;
    }

    setState(() {
      _capturing = true;
      _progress = 0;
      _resultMessage = null;
      _resultSucceeded = null;
      _instruction = 'Regardez la caméra, visage bien centré.';
    });

    // FACE_STREAM_OPTIMIZATION_V1
    final frames = <String>[];
    final useStream =
        !_isEnrollment &&
        (kIsWeb || defaultTargetPlatform == TargetPlatform.iOS) &&
        controller.supportsImageStreaming();
    var streamStarted = false;
    var detectionProbeStarted = false;
    var lastFrameMs = -120;
    final phases = _isEnrollment
        ? <({Duration duration, String instruction})>[
            (
              duration: const Duration(milliseconds: 1000),
              instruction: 'Regardez la caméra, visage bien centré.',
            ),
            (
              duration: const Duration(milliseconds: 2200),
              instruction: 'Tournez lentement la tête vers la GAUCHE…',
            ),
            (
              duration: const Duration(milliseconds: 2200),
              instruction: '…puis revenez lentement vers la DROITE.',
            ),
            (
              duration: const Duration(milliseconds: 600),
              instruction: 'Analyse de la séquence…',
            ),
          ]
        : <({Duration duration, String instruction})>[
            (
              duration: const Duration(milliseconds: 350),
              instruction: 'Regardez la caméra, visage bien centré.',
            ),
            (
              duration: const Duration(milliseconds: 650),
              instruction: 'Tournez la tête vers la GAUCHE…',
            ),
            (
              duration: const Duration(milliseconds: 650),
              instruction: '…puis revenez vers la DROITE.',
            ),
            (
              duration: const Duration(milliseconds: 100),
              instruction: 'Analyse de la séquence…',
            ),
          ];
    final total = phases.fold<int>(
      0,
      (sum, phase) => sum + phase.duration.inMilliseconds,
    );
    // Le service conserve son minimum de 10 trames ; 12 laissent une marge
    // aux images où le visage n’est pas exploitable sans envoyer 60 photos.
    final captureDeadline = _isEnrollment ? total : 3500;
    final captureInterval = Duration(
      milliseconds: _isEnrollment ? 180 : (useStream ? 40 : 20),
    );
    final stopwatch = Stopwatch()..start();
    Stopwatch? authRequestTimer;
    var phaseIndex = -1;

    try {
      if (useStream) {
        await controller.startImageStream((frame) {
          if (!mounted || _cancelled || !_capturing) return;
          if (frames.length >= _maxVerifyFrames) return;

          final now = stopwatch.elapsedMilliseconds;
          if (now - lastFrameMs < 120) return;
          if (frame.planes.length != 1) return;

          final plane = frame.planes.first;
          if (plane.bytesPerPixel != 4) return;

          try {
            final image = img.Image.fromBytes(
              width: frame.width,
              height: frame.height,
              bytes: plane.bytes.buffer,
              bytesOffset: plane.bytes.offsetInBytes,
              rowStride: plane.bytesPerRow,
              numChannels: 4,
              order: !kIsWeb && defaultTargetPlatform == TargetPlatform.iOS
                  ? img.ChannelOrder.bgra
                  : img.ChannelOrder.rgba,
            );

            frames.add(base64Encode(img.encodeJpg(image, quality: 82)));
            if (!detectionProbeStarted) {
              detectionProbeStarted = true;
              unawaited(_detectFirstFrame(frames.first));
            }

            lastFrameMs = now;
          } catch (error) {
            debugPrint('FACE_STREAM_ERROR: $error');
          }
        });

        streamStarted = true;
        stopwatch.reset();
        debugPrint('FACE_STREAM_STARTED');
      }

      while (mounted && !_cancelled) {
        final elapsed = stopwatch.elapsedMilliseconds;
        if (elapsed >= captureDeadline ||
            (elapsed >= total &&
                (_isEnrollment || frames.length >= _verifyTargetFrames))) {
          break;
        }

        var accumulated = 0;
        var currentPhase = !_isEnrollment && elapsed >= total
            ? phases.length
            : 0;
        if (currentPhase < phases.length) {
          for (var index = 0; index < phases.length; index++) {
            accumulated += phases[index].duration.inMilliseconds;
            if (elapsed < accumulated) {
              currentPhase = index;
              break;
            }
          }
        }

        if (phaseIndex != currentPhase) {
          phaseIndex = currentPhase;
          setState(() {
            _instruction = currentPhase == phases.length
                ? 'Gardez votre visage dans le cadre…'
                : phases[currentPhase].instruction;
          });
        }

        if (!useStream && frames.length < _maxVerifyFrames) {
          final image = await _captureOriginalFrame(controller);
          if (image != null) {
            frames.add(image);
            if (!detectionProbeStarted) {
              detectionProbeStarted = true;
              unawaited(_detectFirstFrame(image));
            }
          }
        }

        if (mounted) {
          setState(() {
            _progress = _isEnrollment
                ? (elapsed / total).clamp(0, 0.96)
                : elapsed < total
                ? (elapsed / total * 0.95).clamp(0, 0.95)
                : (0.95 + (elapsed - total) / (captureDeadline - total) * 0.04)
                      .clamp(0.95, 0.99);
          });
        }
        await Future<void>.delayed(captureInterval);
      }

      if (streamStarted && controller.value.isStreamingImages) {
        await controller.stopImageStream();
        streamStarted = false;
      }

      if (!mounted || _cancelled) return;
      debugPrint(
        'FACE_CAPTURE_TOTAL_MS=${stopwatch.elapsedMilliseconds} '
        'FRAMES=${frames.length}',
      );

      if (frames.length < 10) {
        throw Exception(
          'Séquence trop courte. Gardez votre visage dans le cadre et recommencez.',
        );
      }

      setState(() {
        _instruction = 'Contrôle de la vivacité et comparaison du visage…';
        _progress = _isEnrollment ? 0.98 : 0.95;
        _isAnalyzing = !_isEnrollment;
      });

      authRequestTimer = Stopwatch()..start();
      final result = _isEnrollment
          ? await FaceAuthService.instance.enroll(frames)
          : await FaceAuthService.instance.verify(
              email: widget.email!,
              frames: frames,
            );
      debugPrint(
        'FACE_AUTH_REQUEST_MS=${authRequestTimer.elapsedMilliseconds} '
        'FRAMES=${frames.length}',
      );

      if (!mounted) return;
      setState(() {
        _isAnalyzing = false;
        _progress = 1;
        _resultSucceeded = _isEnrollment || result['verified'] == true;
        if (!_isEnrollment) _detected = result['verified'] == true;
        _resultMessage = result['message']?.toString() ?? 'Analyse terminée.';
        _instruction = _resultMessage!;
      });

      if (!_isEnrollment &&
          result['verified'] == true &&
          result['token'] != null) {
        await AuthService.instance.acceptFaceSession(result);
        if (!mounted) return;
        _stopCamera();
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(builder: (_) => const DashboardScreen()),
          (route) => false,
        );
      }
    } catch (error) {
      if (authRequestTimer != null) {
        debugPrint(
          'FACE_AUTH_REQUEST_FAILED_MS=${authRequestTimer.elapsedMilliseconds} '
          'FRAMES=${frames.length}',
        );
      }
      if (!mounted || _cancelled) return;
      setState(() {
        _isAnalyzing = false;
        _resultSucceeded = false;
        _resultMessage = _faceError(error);
        _instruction = _resultMessage!;
      });
    } finally {
      if (streamStarted && identical(_controller, controller)) {
        try {
          if (controller.value.isStreamingImages) {
            await controller.stopImageStream();
          }
        } catch (_) {}
      }

      frames.clear();
      if (mounted && !_cancelled) {
        setState(() {
          _isAnalyzing = false;
          _capturing = false;
        });
      }
    }
  }

  String _faceError(Object error) {
    if (error is DioException &&
        (error.type == DioExceptionType.connectionTimeout ||
            error.type == DioExceptionType.sendTimeout ||
            error.type == DioExceptionType.receiveTimeout)) {
      return 'La vérification prend trop de temps. Réessayez ou utilisez la connexion classique.';
    }
    return ApiClient.instance.errorMessage(error);
  }

  void _cancel() {
    _cancelled = true;
    _stopCamera();
    if (mounted) Navigator.pop(context, false);
  }

  void _stopCamera() {
    final controller = _controller;
    _controller = null;
    setNaturalPreviewTint(false);
    if (controller != null) unawaited(controller.dispose());
  }

  @override
  void dispose() {
    _cancelled = true;
    _stopCamera();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final failure = _resultSucceeded == false;
    final success = _resultSucceeded == true;

    return Scaffold(
      backgroundColor: const Color(0xFFF4F8FC),
      appBar: AppBar(
        backgroundColor: Colors.white,
        foregroundColor: _navy,
        title: Text(
          _isEnrollment ? 'Enregistrer mon visage' : 'Vérification faciale',
        ),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 680),
            child: ListView(
              padding: const EdgeInsets.all(18),
              children: [
                if (!_isEnrollment)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Text(
                      'Compte : ${widget.email ?? ''}',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: _navy,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                Container(
                  clipBehavior: Clip.antiAlias,
                  decoration: BoxDecoration(
                    color: const Color(0xFF101722),
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(color: const Color(0xFFDCE5F0)),
                  ),
                  child: AspectRatio(
                    aspectRatio: 4 / 3,
                    child: _cameraReady && _controller != null
                        ? Stack(
                            fit: StackFit.expand,
                            children: [
                              ColorFiltered(
                                colorFilter: const ColorFilter.matrix([
                                  1.02,
                                  0,
                                  0,
                                  0,
                                  2,
                                  0,
                                  1.01,
                                  0,
                                  0,
                                  1,
                                  0,
                                  0,
                                  0.98,
                                  0,
                                  0,
                                  0,
                                  0,
                                  0,
                                  1,
                                  0,
                                ]),
                                child: CameraPreview(_controller!),
                              ),
                              IgnorePointer(
                                child: CustomPaint(
                                  painter: _FaceOvalPainter(
                                    detected: _detected,
                                  ),
                                ),
                              ),
                              Positioned(
                                top: 14,
                                left: 14,
                                child: _DetectionBadge(detected: _detected),
                              ),
                            ],
                          )
                        : Center(
                            child: _cameraBusy
                                ? const CircularProgressIndicator(
                                    color: Colors.white,
                                  )
                                : const Icon(
                                    Icons.videocam_off,
                                    color: Colors.white70,
                                    size: 52,
                                  ),
                          ),
                  ),
                ),
                const SizedBox(height: 18),
                Text(
                  _instruction,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: _navy,
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 14),
                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: LinearProgressIndicator(
                    value: _isAnalyzing ? null : _progress,
                    minHeight: 9,
                    backgroundColor: const Color(0xFFDCE5F0),
                    valueColor: AlwaysStoppedAnimation<Color>(
                      success ? const Color(0xFF14804A) : _blue,
                    ),
                  ),
                ),
                if (_resultMessage != null) ...[
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(13),
                    decoration: BoxDecoration(
                      color: success
                          ? const Color(0xFFE9F7EF)
                          : const Color(0xFFFFF1F2),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          success
                              ? Icons.check_circle_outline
                              : Icons.error_outline,
                          color: success
                              ? const Color(0xFF14804A)
                              : const Color(0xFFD00012),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            _resultMessage!,
                            style: TextStyle(
                              color: success
                                  ? const Color(0xFF12633C)
                                  : const Color(0xFF9F1239),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 18),
                if (_isEnrollment && success)
                  ElevatedButton.icon(
                    onPressed: () => Navigator.pop(context, true),
                    icon: const Icon(Icons.check),
                    label: const Text('Terminer'),
                    style: _primaryButtonStyle,
                  )
                else if (_isEnrollment && _cameraReady && !_capturing)
                  ElevatedButton.icon(
                    onPressed: _runSequence,
                    icon: Icon(
                      failure ? Icons.refresh : Icons.face_retouching_natural,
                    ),
                    label: Text(
                      failure ? 'Recommencer' : 'Démarrer l’enregistrement',
                    ),
                    style: _primaryButtonStyle,
                  )
                else if (!_isEnrollment &&
                    _cameraReady &&
                    !_capturing &&
                    _resultSucceeded != null)
                  ElevatedButton.icon(
                    onPressed: _runSequence,
                    icon: const Icon(Icons.refresh),
                    label: const Text('Recommencer'),
                    style: _primaryButtonStyle,
                  )
                else if (_cameraBusy)
                  const Center(child: CircularProgressIndicator(color: _blue))
                else if (!_cameraReady)
                  ElevatedButton.icon(
                    onPressed: _initializeCamera,
                    icon: const Icon(Icons.refresh),
                    label: const Text('Réessayer d’ouvrir la caméra'),
                    style: _primaryButtonStyle,
                  )
                else
                  const Center(child: CircularProgressIndicator(color: _blue)),
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  onPressed: _cancel,
                  icon: const Icon(Icons.close),
                  label: const Text('Annuler'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: _navy,
                    minimumSize: const Size.fromHeight(48),
                    side: const BorderSide(color: _blue),
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Les images originales sont analysées temporairement pour le contrôle de vivacité. Elles ne sont pas conservées.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Color(0xFF64748B),
                    fontSize: 11,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  ButtonStyle get _primaryButtonStyle => ElevatedButton.styleFrom(
    backgroundColor: _blue,
    foregroundColor: Colors.white,
    minimumSize: const Size.fromHeight(52),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
  );
}

class _DetectionBadge extends StatelessWidget {
  const _DetectionBadge({required this.detected});

  final bool detected;

  @override
  Widget build(BuildContext context) {
    final color = detected ? const Color(0xFF14804A) : const Color(0xFF64748B);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.70),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            detected ? Icons.check_circle : Icons.face_outlined,
            color: detected ? const Color(0xFF53D18B) : Colors.white70,
            size: 17,
          ),
          const SizedBox(width: 7),
          Text(
            detected ? 'Visage détecté' : 'Recherche du visage',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _FaceOvalPainter extends CustomPainter {
  const _FaceOvalPainter({required this.detected});

  final bool detected;

  @override
  void paint(Canvas canvas, Size size) {
    final oval = Rect.fromCenter(
      center: Offset(size.width / 2, size.height / 2),
      width: size.width * 0.52,
      height: size.height * 0.78,
    );
    final paint = Paint()
      ..color = detected
          ? const Color(0xFF53D18B)
          : Colors.white.withValues(alpha: 0.85)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3;
    canvas.drawOval(oval, paint);

    final shade = Paint()..color = Colors.black.withValues(alpha: 0.10);
    final path = Path()
      ..addRect(Offset.zero & size)
      ..addOval(oval)
      ..fillType = PathFillType.evenOdd;
    canvas.drawPath(path, shade);
  }

  @override
  bool shouldRepaint(covariant _FaceOvalPainter oldDelegate) =>
      oldDelegate.detected != detected;
}
