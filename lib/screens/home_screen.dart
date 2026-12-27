import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../models/cat_mood.dart';
import '../models/love_note.dart';
import '../services/note_sync_service.dart';
import '../services/storage_service.dart';
import '../widgets/couple_pairing_dialog.dart';
import '../widgets/widget_preview_card.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({
    super.key,
    required this.supabaseReady,
    this.supabaseError,
  });

  final bool supabaseReady;
  final String? supabaseError;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with WidgetsBindingObserver {
  final _storage = StorageService();
  final _syncService = NoteSyncService();
  final _noteController = TextEditingController();

  CoupleConfig? _config;
  LoveNote _liveNote = LoveNote.placeholder;
  CatMood _selectedMood = CatMood.orange;
  StreamSubscription<LoveNote?>? _noteSubscription;
  Timer? _clockTimer;

  bool _loading = true;
  bool _sending = false;
  bool _isConnected = false;
  bool _canPinWidget = false;
  String? _syncError;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _noteController.addListener(_onDraftChanged);
    // Refresh relative timestamps ("2m ago") every minute.
    _clockTimer = Timer.periodic(const Duration(minutes: 1), (_) {
      if (mounted && _liveNote.updatedAt != null) {
        setState(() {});
      }
    });
    unawaited(_bootstrap());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _clockTimer?.cancel();
    _noteSubscription?.cancel();
    _noteController.removeListener(_onDraftChanged);
    _noteController.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      final config = _config;
      if (config != null && widget.supabaseReady) {
        unawaited(_refreshFromServer(config.coupleCode, resubscribe: true));
      }
    }
  }

  void _onDraftChanged() {
    if (mounted) setState(() {});
  }

  Future<void> _bootstrap() async {
    final config = await _storage.loadCoupleConfig();
    final cached = await _storage.loadCachedNote();
    final canPin = await _syncService.isPinWidgetSupported();

    if (!mounted) return;
    setState(() {
      _config = config;
      if (cached != null) {
        _liveNote = cached;
        _selectedMood = cached.mood;
      }
      _canPinWidget = canPin;
      _loading = false;
    });

    if (config == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) unawaited(_openPairingDialog(dismissible: false));
      });
    } else {
      unawaited(
        _syncService.pushToHomeWidget(
          cached ?? _liveNote,
          coupleCode: config.coupleCode,
        ),
      );
      unawaited(_syncService.startBackgroundLiveSync());
      _subscribeToCouple(config.coupleCode);
    }
  }

  Future<void> _refreshFromServer(
    String coupleCode, {
    bool resubscribe = false,
  }) async {
    if (!widget.supabaseReady) return;
    try {
      final latest = await _syncService.fetchLatestNote(coupleCode);
      if (!mounted) return;
      setState(() {
        _isConnected = true;
        _syncError = null;
        if (latest != null) {
          _liveNote = latest;
        }
      });
      if (latest != null) {
        await _storage.cacheNote(latest);
        await _syncService.pushToHomeWidget(latest, coupleCode: coupleCode);
      }
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _isConnected = false;
        _syncError = 'Offline or sync paused. Pull down to retry.';
      });
    }

    if (resubscribe && mounted) {
      _subscribeToCouple(coupleCode);
    }
  }

  void _subscribeToCouple(String coupleCode) {
    _noteSubscription?.cancel();
    if (!widget.supabaseReady) {
      setState(() {
        _isConnected = false;
        _syncError = widget.supabaseError ??
            'Live sync is unavailable right now. Notes will save locally.';
      });
      return;
    }

    setState(() {
      _syncError = null;
      _isConnected = false;
    });

    // Fetch immediately so the widget updates fast even before the first stream frame.
    unawaited(_syncService.fetchLatestNote(coupleCode).then((latest) {
      if (!mounted) return;
      setState(() {
        _isConnected = true;
        _syncError = null;
        if (latest != null) {
          _liveNote = latest;
          if (_noteController.text.trim().isEmpty) {
            _selectedMood = latest.mood;
          }
        }
      });
      if (latest != null) {
        unawaited(_storage.cacheNote(latest));
        unawaited(
          _syncService.pushToHomeWidget(latest, coupleCode: coupleCode),
        );
      }
    }).catchError((Object _) {
      // Realtime listener will report any persistent error.
    }));

    _noteSubscription = _syncService.watchCoupleNote(coupleCode).listen(
      (incoming) {
        if (!mounted) return;
        setState(() {
          _isConnected = true;
          _syncError = null;
          if (incoming != null) {
            _liveNote = incoming;
            if (_noteController.text.trim().isEmpty) {
              _selectedMood = incoming.mood;
            }
          }
        });
        if (incoming != null) {
          unawaited(_storage.cacheNote(incoming));
          unawaited(
            _syncService.pushToHomeWidget(incoming, coupleCode: coupleCode),
          );
        }
      },
      onError: (Object error) {
        if (!mounted) return;
        setState(() {
          _isConnected = false;
          _syncError = 'Sync paused — check your connection and pull to retry.';
        });
      },
    );
  }

  Future<void> _openPairingDialog({bool dismissible = true}) async {
    final result = await showCouplePairingDialog(
      context,
      initialConfig: _config,
      dismissible: dismissible,
    );
    if (result == null) return;

    await _storage.saveCoupleConfig(
      nickname: result.nickname,
      coupleCode: result.coupleCode,
    );
    if (!mounted) return;
    setState(() => _config = result);
    unawaited(
      _syncService.pushToHomeWidget(_liveNote, coupleCode: result.coupleCode),
    );
    unawaited(_syncService.startBackgroundLiveSync());
    _subscribeToCouple(result.coupleCode);
    _showSnack('Paired with ${result.coupleCode} as ${result.nickname} 🍊');
  }

  void _applyPreset(QuickPreset preset) {
    _noteController.text = preset.text;
    _noteController.selection = TextSelection.collapsed(
      offset: preset.text.length,
    );
    setState(() {
      _selectedMood = preset.mood;
    });
  }

  Future<void> _shareInvite() async {
    final config = _config;
    if (config == null) {
      await _openPairingDialog(dismissible: false);
      return;
    }
    await _syncService.shareCoupleInvite(
      coupleCode: config.coupleCode,
      nickname: config.nickname,
    );
  }

  Future<void> _sendNote() async {
    final config = _config;
    if (config == null) {
      await _openPairingDialog(dismissible: false);
      return;
    }

    final typedText = _noteController.text.trim();
    final moodChanged = _selectedMood != _liveNote.mood;
    if (typedText.isEmpty && !moodChanged) {
      _showSnack('Write a sweet note or pick a new mood 💌');
      return;
    }

    final outgoing = LoveNote(
      note: typedText.isNotEmpty ? typedText : _liveNote.note,
      sender: config.nickname,
      mood: _selectedMood,
      updatedAt: DateTime.now(),
    );

    setState(() => _sending = true);
    var syncedLive = false;
    try {
      await _storage.cacheNote(outgoing);
      await _syncService.pushToHomeWidget(
        outgoing,
        coupleCode: config.coupleCode,
      );

      if (widget.supabaseReady) {
        await _syncService.sendNote(
          coupleCode: config.coupleCode,
          note: outgoing,
        );
        syncedLive = true;
      }

      if (!mounted) return;
      setState(() {
        _liveNote = outgoing;
        if (syncedLive) {
          _isConnected = true;
          _syncError = null;
        }
      });
      _noteController.clear();
      FocusScope.of(context).unfocus();
      _showSnack(
        syncedLive
            ? 'Sent to both orange cat widgets! 🧡'
            : 'Saved on your widget (offline mode).',
      );
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _isConnected = false;
        _syncError = 'Saved locally — couldn\'t reach partner. Try again.';
      });
      _showSnack('Saved locally, but couldn\'t sync right now.');
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _pinWidget() async {
    try {
      await _syncService.requestPinWidget();
    } catch (_) {
      _showSnack('Long-press your home screen → Widgets → Orange Cat Notes');
    }
  }

  void _showSnack(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
        backgroundColor: const Color(0xFF4A2C1D),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final draftText = _noteController.text.trim();
    final isPreviewingDraft = draftText.isNotEmpty;
    final isPreviewingMood =
        !isPreviewingDraft && _selectedMood != _liveNote.mood;
    final previewNote = isPreviewingDraft
        ? LoveNote(
            note: draftText,
            sender: _config?.nickname ?? 'You',
            mood: _selectedMood,
          )
        : _liveNote.copyWith(mood: _selectedMood);

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 20,
        title: const Row(
          children: [
            Text('🍊', style: TextStyle(fontSize: 22)),
            SizedBox(width: 8),
            Text(
              'Orange Cat Notes',
              style: TextStyle(
                fontWeight: FontWeight.w800,
                color: Color(0xFF4A2C1D),
              ),
            ),
          ],
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: ActionChip(
              onPressed: () => _openPairingDialog(),
              backgroundColor: const Color(0xFFFFE7CE),
              side: const BorderSide(color: Color(0xFFFFB77B)),
              avatar: const Icon(
                Icons.key_rounded,
                size: 16,
                color: Color(0xFFB35316),
              ),
              label: Text(
                _config?.coupleCode ?? 'Pair',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF6B3E26),
                ),
              ),
            ),
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : SafeArea(
              child: RefreshIndicator(
                color: const Color(0xFFFF8C42),
                onRefresh: () async {
                  final config = _config;
                  if (config != null) {
                    await _refreshFromServer(config.coupleCode);
                  }
                },
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(18, 6, 18, 28),
                  children: [
                    if (_syncError != null) ...[
                      Container(
                        margin: const EdgeInsets.only(bottom: 12),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFFEAD9),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: const Color(0xFFFFB273)),
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.cloud_off_rounded,
                              size: 18,
                              color: Color(0xFFC2591A),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                _syncError!,
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: Color(0xFF6B3E26),
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            if (_config != null && widget.supabaseReady)
                              IconButton(
                                tooltip: 'Retry sync',
                                visualDensity: VisualDensity.compact,
                                onPressed: () =>
                                    _refreshFromServer(_config!.coupleCode),
                                icon: const Icon(
                                  Icons.refresh_rounded,
                                  size: 18,
                                  color: Color(0xFFB35316),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ],
                    WidgetPreviewCard(
                      note: previewNote,
                      isLiveSynced: _isConnected,
                      isPaired: _config != null,
                      isPreviewingDraft: isPreviewingDraft || isPreviewingMood,
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        if (_config != null)
                          TextButton.icon(
                            onPressed: _shareInvite,
                            icon: const Icon(Icons.share_rounded, size: 17),
                            label: const Text('Share code (WhatsApp)'),
                            style: TextButton.styleFrom(
                              foregroundColor: const Color(0xFF2E7D32),
                            ),
                          ),
                        if (_canPinWidget)
                          TextButton.icon(
                            onPressed: _pinWidget,
                            icon: const Icon(
                              Icons.add_to_home_screen_rounded,
                              size: 18,
                            ),
                            label: const Text('Add widget'),
                            style: TextButton.styleFrom(
                              foregroundColor: const Color(0xFFB35316),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 10),

                    // Mood selector section
                    const Text(
                      'Pick a Cat Mood',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF4A2C1D),
                      ),
                    ),
                    const SizedBox(height: 10),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: CatMood.values.map((mood) {
                          final selected = _selectedMood == mood;
                          return Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: ChoiceChip(
                              selected: selected,
                              onSelected: (_) {
                                setState(() {
                                  _selectedMood = mood;
                                });
                              },
                              label: Text('${mood.emoji} ${mood.label}'),
                              showCheckmark: false,
                              selectedColor: mood.softBg,
                              backgroundColor: Colors.white,
                              side: BorderSide(
                                color: selected
                                    ? mood.accentColor
                                    : const Color(0xFFFFD8B5),
                                width: selected ? 2 : 1.2,
                              ),
                              labelStyle: TextStyle(
                                fontWeight: FontWeight.w700,
                                color: selected
                                    ? mood.accentColor
                                    : const Color(0xFF6B3E26),
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(999),
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                    const SizedBox(height: 20),

                    // Custom love-note composer
                    const Text(
                      'Send a Love Note',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF4A2C1D),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(
                          color: const Color(0xFFFFD1A3),
                          width: 1.5,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color:
                                const Color(0xFF4A2C1D).withValues(alpha: 0.05),
                            blurRadius: 12,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          TextField(
                            controller: _noteController,
                            maxLength: LoveNote.maxNoteLength,
                            maxLines: 2,
                            textInputAction: TextInputAction.send,
                            onSubmitted: (_) => _sendNote(),
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFF4A2C1D),
                            ),
                            decoration: const InputDecoration(
                              hintText: 'Write something sweet (max 64 chars)...',
                              hintStyle: TextStyle(color: Color(0xFFB3917B)),
                              border: InputBorder.none,
                            ),
                          ),
                          const SizedBox(height: 8),
                          FilledButton.icon(
                            onPressed: _sending ? null : _sendNote,
                            style: FilledButton.styleFrom(
                              backgroundColor: const Color(0xFFFF8C42),
                              foregroundColor: Colors.white,
                              disabledBackgroundColor: const Color(0xFFFFC599),
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(18),
                              ),
                            ),
                            icon: _sending
                                ? const SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2.2,
                                      color: Colors.white,
                                    ),
                                  )
                                : const Icon(Icons.send_rounded),
                            label: Text(
                              _sending ? 'Sending...' : 'Send to Shared Widget',
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 22),

                    // Quick romantic preset chips
                    const Text(
                      'Quick Sweet Notes',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF4A2C1D),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: kLoveNotePresets.map((preset) {
                        return ActionChip(
                          onPressed: () => _applyPreset(preset),
                          backgroundColor: Colors.white,
                          side: const BorderSide(color: Color(0xFFFFD8B5)),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                          avatar: Text(
                            preset.mood.emoji,
                            style: const TextStyle(fontSize: 14),
                          ),
                          label: Text(
                            preset.text,
                            style: const TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFF5D3A26),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ],
                ),
              ),
            ),
    );
  }
}
