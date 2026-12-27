import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../services/note_sync_service.dart';
import '../services/storage_service.dart';

Future<CoupleConfig?> showCouplePairingDialog(
  BuildContext context, {
  CoupleConfig? initialConfig,
  bool dismissible = true,
}) {
  return showDialog<CoupleConfig>(
    context: context,
    barrierDismissible: dismissible,
    builder: (context) => _CouplePairingDialog(
      initialConfig: initialConfig,
      dismissible: dismissible,
    ),
  );
}

class _CouplePairingDialog extends StatefulWidget {
  const _CouplePairingDialog({
    this.initialConfig,
    required this.dismissible,
  });

  final CoupleConfig? initialConfig;
  final bool dismissible;

  @override
  State<_CouplePairingDialog> createState() => _CouplePairingDialogState();
}

class _CouplePairingDialogState extends State<_CouplePairingDialog> {
  final _formKey = GlobalKey<FormState>();
  final _syncService = NoteSyncService();
  late final TextEditingController _nicknameController;
  late final TextEditingController _codeController;

  static const _codeWords = [
    'ORANGE',
    'PEACH',
    'CITRUS',
    'HONEY',
    'PURR',
    'MEOW',
    'CUDDLE',
    'SWEET',
  ];

  @override
  void initState() {
    super.initState();
    _nicknameController = TextEditingController(
      text: widget.initialConfig?.nickname ?? '',
    );
    _codeController = TextEditingController(
      text: widget.initialConfig?.coupleCode ?? '',
    );
  }

  @override
  void dispose() {
    _nicknameController.dispose();
    _codeController.dispose();
    super.dispose();
  }

  void _generateCode() {
    final rng = Random();
    final word = _codeWords[rng.nextInt(_codeWords.length)];
    final num = 100 + rng.nextInt(900);
    setState(() {
      _codeController.text = '$word-$num';
    });
  }

  Future<void> _shareCode() async {
    final code = StorageService.normalizeCode(_codeController.text);
    final nick = _nicknameController.text.trim();
    if (code.length < StorageService.minCodeLength) {
      _generateCode();
    }
    await _syncService.shareCoupleInvite(
      coupleCode: StorageService.normalizeCode(_codeController.text),
      nickname: nick.isEmpty ? 'Me' : nick,
    );
  }

  void _submit() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final nickname = _nicknameController.text.trim();
    final code = StorageService.normalizeCode(_codeController.text);
    Navigator.of(context).pop(
      CoupleConfig(nickname: nickname, coupleCode: code),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: const Color(0xFFFFF6EC),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(28),
        side: const BorderSide(color: Color(0xFFFFD1A3), width: 2),
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                '🍊 Pair Your Widgets',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF4A2C1D),
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'No account needed! Enter your nickname and the same secret couple code on both phones.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 13.5,
                  height: 1.35,
                  color: Color(0xFF7B5640),
                ),
              ),
              const SizedBox(height: 20),
              TextFormField(
                controller: _nicknameController,
                textCapitalization: TextCapitalization.words,
                maxLength: StorageService.maxNicknameLength,
                decoration: InputDecoration(
                  labelText: 'Your nickname',
                  hintText: 'e.g. Alex or Maya',
                  prefixIcon: const Icon(Icons.favorite_rounded),
                  filled: true,
                  fillColor: Colors.white,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(18),
                    borderSide: const BorderSide(color: Color(0xFFFFD1A3)),
                  ),
                ),
                validator: (val) {
                  if (val == null || val.trim().isEmpty) {
                    return 'Please enter your nickname';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: _codeController,
                textCapitalization: TextCapitalization.characters,
                maxLength: StorageService.maxCodeLength,
                decoration: InputDecoration(
                  labelText: 'Secret couple code',
                  hintText: 'e.g. ORANGE-420',
                  prefixIcon: const Icon(Icons.key_rounded),
                  suffixIcon: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        tooltip: 'Generate cute code',
                        onPressed: _generateCode,
                        icon: const Icon(Icons.auto_awesome_rounded),
                      ),
                      IconButton(
                        tooltip: 'Share code via WhatsApp',
                        onPressed: _shareCode,
                        icon: const Icon(Icons.share_rounded),
                      ),
                    ],
                  ),
                  filled: true,
                  fillColor: Colors.white,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(18),
                    borderSide: const BorderSide(color: Color(0xFFFFD1A3)),
                  ),
                ),
                validator: (val) {
                  final normalized = StorageService.normalizeCode(val ?? '');
                  if (normalized.length < StorageService.minCodeLength) {
                    return 'Use at least 3 letters/numbers';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: _submit,
                style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xFFFF8C42),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(18),
                  ),
                ),
                icon: const Icon(Icons.link_rounded),
                label: const Text(
                  'Connect & Sync',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
                ),
              ),
              if (widget.dismissible) ...[
                const SizedBox(height: 8),
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text(
                    'Cancel',
                    style: TextStyle(color: Color(0xFF7B5640)),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
