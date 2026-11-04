import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../Models/language_model.dart';
import '../Models/chat_history_model.dart';
import '../Services/audio_recorder_service.dart';
import '../Services/auth_service.dart';
import '../Services/cloud_api_service.dart';
import '../Services/chat_history_service.dart';
import '../Services/native_speech_helper.dart';
import '../Services/speech_helper.dart';

class ChatbotScreen extends StatefulWidget {
  const ChatbotScreen({super.key});

  @override
  State<ChatbotScreen> createState() => _ChatbotScreenState();
}

class _ChatbotScreenState extends State<ChatbotScreen>
    with SingleTickerProviderStateMixin {
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final AudioRecorderService _audioRecorder = AudioRecorderService();
  final CloudApiService _cloudApi = CloudApiService();

  late AnimationController _pulseController;
  late Animation<double> _pulseAnimation;

  AppLanguage _selectedLanguage = AppLanguage.defaultLanguage();

  bool _isRecording = false;
  bool _usingLiveSpeech = false;
  bool _isProcessingVoice = false;
  bool _isBotThinking = false;
  bool _isTranslatingAll = false;
  int _recordingSeconds = 0;
  Timer? _recordingTimer;

  List<ChatMessageModel> _messages = [];
  List<ChatSession> _chatHistory = [];
  String? _currentSessionId;
  StreamSubscription<List<ChatSession>>? _chatSessionsSub;
  StreamSubscription<List<ChatMessageModel>>? _messagesSub;
  final AuthService _authService = AuthService();
  final ChatHistoryService _chatHistoryService = ChatHistoryService();

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    )..repeat(reverse: true);

    _pulseAnimation = Tween<double>(begin: 1.0, end: 1.25).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );

    _loadChatSessions();
  }

  void _loadChatSessions() {
    final userId = _authService.currentUserId;
    if (userId != null) {
      _chatSessionsSub = _chatHistoryService.getUserChatSessions(userId).listen(
        (sessions) {
          if (mounted) {
            setState(() {
              _chatHistory = sessions;
            });
            if (_currentSessionId == null && sessions.isEmpty) {
              _startNewChat();
            } else if (_currentSessionId == null && sessions.isNotEmpty) {
              _loadMessagesForSession(sessions.first.id);
            }
          }
        },
        onError: (error) {
          debugPrint('[ChatHistory] Error loading sessions: $error');
          if (mounted) _startNewChat();
        },
      );
    } else {
      _startNewChat();
    }
  }

  void _startNewChat() {
    setState(() {
      _currentSessionId = null;
      _messages = [
        ChatMessageModel(
          text: 'Hello! I am your AI Legal Assistant. How can I help you today with your legal queries?',
          isBot: true,
          timestamp: DateTime.now(),
          originalText: 'Hello! I am your AI Legal Assistant. How can I help you today with your legal queries?',
          languageCode: 'en',
        ),
      ];
    });
  }

  void _loadMessagesForSession(String sessionId) {
    setState(() {
      _currentSessionId = sessionId;
      _messages = [];
    });
    _messagesSub?.cancel();
    _messagesSub = _chatHistoryService.getChatMessages(sessionId).listen((msgs) {
      if (mounted) {
        setState(() {
          _messages = msgs.isEmpty ? [
            ChatMessageModel(
              text: 'Hello! I am your AI Legal Assistant. How can I help you today with your legal queries?',
              isBot: true,
              timestamp: DateTime.now(),
              originalText: 'Hello! I am your AI Legal Assistant. How can I help you today with your legal queries?',
              languageCode: 'en',
            )
          ] : msgs;
        });
        _scrollToBottom();
      }
    });
  }

  @override
  void dispose() {
    _chatSessionsSub?.cancel();
    _messagesSub?.cancel();
    _recordingTimer?.cancel();
    if (kIsWeb && WebSpeechHelper.isListening) {
      WebSpeechHelper.stopListening();
    }
    if (!kIsWeb && NativeSpeechHelper.isListening) {
      NativeSpeechHelper.stopListening();
    }
    _pulseController.dispose();
    _audioRecorder.dispose();
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  // ===========================================================================
  // UNIVERSAL REAL-TIME LANGUAGE SWITCHING (Translates whole chat history)
  // ===========================================================================

  Future<void> _changeLanguage(AppLanguage newLanguage) async {
    if (_selectedLanguage.code == newLanguage.code) return;

    setState(() {
      _selectedLanguage = newLanguage;
      _isTranslatingAll = true;
    });

    _showSnackBar(
      'Translating chat to ${newLanguage.name} (${newLanguage.nativeName})...',
    );

    for (int i = 0; i < _messages.length; i++) {
      final msg = _messages[i];
      final sourceText = msg.originalText ?? msg.text;

      if (newLanguage.code == 'en' && msg.originalText != null) {
        if (mounted) {
          setState(() {
            _messages[i].text = msg.originalText!;
            _messages[i].languageCode = 'en';
          });
        }
        continue;
      }

      try {
        final result = await _cloudApi.translateText(
          text: sourceText,
          targetLanguage: newLanguage.code,
        );

        if (mounted && result.translatedText.isNotEmpty) {
          setState(() {
            _messages[i].text = result.translatedText;
            _messages[i].languageCode = newLanguage.code;
          });
        }
      } catch (e) {
        debugPrint('Error translating message $i to ${newLanguage.code}: $e');
      }
    }

    if (mounted) {
      setState(() {
        _isTranslatingAll = false;
      });
      _showSnackBar(
        'Chat updated to ${newLanguage.name} (${newLanguage.nativeName})',
      );
    }
  }

  // ===========================================================================
  // VOICE INPUT (Puts text directly into text field)
  // ===========================================================================

  Future<void> _toggleRecording() async {
    if (_isRecording) {
      await _stopRecording();
    } else {
      await _startRecording();
    }
  }

  Future<void> _startRecording() async {
    // 1. Web Speech in Chrome/Edge
    if (kIsWeb && WebSpeechHelper.isSupported) {
      setState(() {
        _isRecording = true;
        _usingLiveSpeech = true;
        _recordingSeconds = 0;
      });

      _startTimer();

      final started = await WebSpeechHelper.startListening(
        languageCode: _selectedLanguage.speechCode,
        onResult: _applyLiveTranscript,
        onError: (error) {
          debugPrint('Web speech recognition error: $error');
          if (mounted) {
            _stopRecording();
            if (error.contains('not-allowed')) {
              _showSnackBar(
                'Please click "Allow" on the microphone prompt in your browser.',
                isError: true,
              );
            }
          }
        },
        onEnd: () {
          if (mounted && _isRecording) {
            _stopRecording();
          }
        },
      );

      if (!started) {
        _usingLiveSpeech = false;
        await _startAudioRecordingFallback();
      }
      return;
    }

    // 2. On-device speech on Android / iOS (same live-into-field behavior as web)
    setState(() {
      _isRecording = true;
      _usingLiveSpeech = true;
      _recordingSeconds = 0;
    });
    _startTimer();

    final nativeStarted = await NativeSpeechHelper.startListening(
      languageCode: _selectedLanguage.speechCode,
      onResult: _applyLiveTranscript,
      onError: (error) {
        debugPrint('Native speech recognition error: $error');
        if (!mounted) return;
        final lower = error.toLowerCase();
        if (lower.contains('permission') ||
            lower.contains('denied') ||
            lower.contains('not allowed') ||
            lower.contains('error_no_match')) {
          if (lower.contains('error_no_match')) {
            return;
          }
          _stopRecording();
          _showSnackBar(
            'Microphone permission is required for voice input.',
            isError: true,
          );
        }
      },
      onEnd: () {
        if (mounted && _isRecording && _usingLiveSpeech) {
          _stopRecording();
        }
      },
    );

    if (nativeStarted) {
      return;
    }

    _usingLiveSpeech = false;
    if (mounted) {
      setState(() {
        _isRecording = false;
      });
    }
    await _startAudioRecordingFallback();
  }

  void _applyLiveTranscript(String transcript, bool isFinal) {
    if (!mounted || transcript.isEmpty) return;
    setState(() {
      _messageController.text = transcript;
      _messageController.selection = TextSelection.fromPosition(
        TextPosition(offset: _messageController.text.length),
      );
    });
  }

  Future<void> _startAudioRecordingFallback() async {
    try {
      final success = await _audioRecorder.startRecording();
      if (!success) {
        _showSnackBar(
          'Microphone permission is required for voice input.',
          isError: true,
        );
        return;
      }

      setState(() {
        _isRecording = true;
        _recordingSeconds = 0;
      });

      _startTimer();
    } catch (e) {
      _showSnackBar('Failed to start recording: $e', isError: true);
    }
  }

  void _startTimer() {
    _recordingTimer?.cancel();
    _recordingTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (mounted) {
        setState(() {
          _recordingSeconds++;
        });
      }
    });
  }

  Future<void> _stopRecording() async {
    _recordingTimer?.cancel();

    final usedLiveSpeech = _usingLiveSpeech ||
        (kIsWeb && WebSpeechHelper.isListening) ||
        (!kIsWeb && NativeSpeechHelper.isListening);

    if (usedLiveSpeech) {
      if (kIsWeb) {
        WebSpeechHelper.stopListening();
      } else {
        await NativeSpeechHelper.stopListening();
      }
      if (!mounted) return;
      setState(() {
        _isRecording = false;
        _usingLiveSpeech = false;
      });
      if (_messageController.text.trim().isNotEmpty) {
        _showSnackBar('Voice input captured in ${_selectedLanguage.name}');
      }
      return;
    }

    setState(() {
      _isRecording = false;
      _usingLiveSpeech = false;
      _isProcessingVoice = true;
    });

    try {
      final audioBytes = await _audioRecorder.stopRecording();
      if (audioBytes == null || audioBytes.isEmpty) {
        setState(() {
          _isProcessingVoice = false;
        });
        return;
      }

      final result = await _cloudApi.speechToText(
        audioBytes: audioBytes,
        speechLanguageCode: _selectedLanguage.speechCode,
      );

      if (mounted) {
        setState(() {
          _isProcessingVoice = false;
        });

        if (result.transcript.isNotEmpty) {
          _messageController.text = result.transcript;
          _messageController.selection = TextSelection.fromPosition(
            TextPosition(offset: _messageController.text.length),
          );
          _showSnackBar(
            'Speech transcribed in ${_selectedLanguage.name}',
          );
        } else {
          _showSnackBar(
            'No speech detected. Please speak clearly into the microphone.',
          );
        }
      }
    } on CloudApiException catch (e) {
      if (mounted) {
        setState(() {
          _isProcessingVoice = false;
        });
        if (e.isPermissionBlocked) {
          _showApiDisabledDialog('Speech-to-Text API');
        } else {
          _showSnackBar(e.message, isError: true);
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isProcessingVoice = false;
        });
        _showSnackBar('Voice recognition error: $e', isError: true);
      }
    }
  }

  Future<void> _cancelRecording() async {
    _recordingTimer?.cancel();
    if (kIsWeb && WebSpeechHelper.isListening) {
      WebSpeechHelper.stopListening();
    }
    if (!kIsWeb) {
      await NativeSpeechHelper.stopListening();
    }
    await _audioRecorder.cancelRecording();
    setState(() {
      _isRecording = false;
      _usingLiveSpeech = false;
      _isProcessingVoice = false;
    });
  }

  // ===========================================================================
  // CHAT MESSAGING & AI / TRANSLATION LOGIC
  // ===========================================================================

  void _sendMessage() async {
    final text = _messageController.text.trim();
    if (text.isEmpty) return;

    final userLanguageCode = _selectedLanguage.code;

    // Create session if it doesn't exist
    final userId = _authService.currentUserId;
    if (_currentSessionId == null && userId != null) {
      _currentSessionId = await _chatHistoryService.createChatSession(
        userId: userId,
        title: text.length > 30 ? '${text.substring(0, 27)}...' : text,
        preview: text,
      );
    }

    final userMessage = ChatMessageModel(
      text: text,
      isBot: false,
      timestamp: DateTime.now(),
      originalText: text,
      languageCode: userLanguageCode,
    );

    setState(() {
      _messages.add(userMessage);
      _messageController.clear();
      _isBotThinking = true;
    });

    _scrollToBottom();
    
    // Save user message
    if (_currentSessionId != null) {
      await _chatHistoryService.addMessageToSession(
        sessionId: _currentSessionId!,
        message: userMessage,
      );
    }

    // Process AI response and translate to selected language
    try {
      final legalResponse = await _cloudApi.askLegalQuestion(question: text);

      String finalResponseText = legalResponse.answer;
      String originalEnglish = legalResponse.answer;
      final sources = legalResponse.sources.map((s) => s.toMap()).toList();

      // If active language is not English, translate response into selected language
      if (_selectedLanguage.code != 'en') {
        try {
          final transResult = await _cloudApi.translateText(
            text: legalResponse.answer,
            targetLanguage: _selectedLanguage.code,
            sourceLanguage: 'en',
          );
          if (transResult.translatedText.isNotEmpty) {
            finalResponseText = transResult.translatedText;
          }
        } catch (e) {
          debugPrint('Translation error in sendMessage: $e');
        }
      }

      final botMessage = ChatMessageModel(
        text: finalResponseText,
        isBot: true,
        timestamp: DateTime.now(),
        originalText: originalEnglish,
        languageCode: _selectedLanguage.code,
        sources: sources,
      );

      if (mounted) {
        setState(() {
          _isBotThinking = false;
          _messages.add(botMessage);
        });
        _scrollToBottom();
      }

      // Save bot message
      if (_currentSessionId != null) {
        await _chatHistoryService.addMessageToSession(
          sessionId: _currentSessionId!,
          message: botMessage,
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isBotThinking = false;
          _messages.add(ChatMessageModel(
            text:
                'I am your AI Legal Assistant. How can I assist you with your legal query?',
            isBot: true,
            timestamp: DateTime.now(),
            originalText:
                'I am your AI Legal Assistant. How can I assist you with your legal query?',
            languageCode: 'en',
          ));
        });
        _scrollToBottom();
      }
    }
  }



  String _getCurrentTime() {
    final now = TimeOfDay.now();
    final hour = now.hourOfPeriod == 0 ? 12 : now.hourOfPeriod;
    final minute = now.minute.toString().padLeft(2, '0');
    final period = now.period == DayPeriod.am ? 'AM' : 'PM';
    return '$hour:$minute $period';
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  void _showSnackBar(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          message,
          style: TextStyle(
            color: isError ? Colors.white : const Color(0xFF06294A),
            fontWeight: FontWeight.w600,
          ),
        ),
        backgroundColor: isError ? Colors.redAccent : const Color(0xFFF2C94C),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        duration: const Duration(seconds: 3),
      ),
    );
  }

  // ===========================================================================
  // LANGUAGE SELECTION MODAL
  // ===========================================================================

  void _showLanguageDialog() {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF0D385E),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return SafeArea(
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color:
                                    const Color(0xFFF2C94C).withOpacity(0.15),
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.translate,
                                color: Color(0xFFF2C94C),
                                size: 20,
                              ),
                            ),
                            const SizedBox(width: 12),
                            const Text(
                              'Select Chat Language',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                        IconButton(
                          onPressed: () => Navigator.pop(context),
                          icon: const Icon(Icons.close, color: Colors.white54),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'All current and future conversation messages will update to your selected language.',
                      style: TextStyle(color: Colors.white60, fontSize: 12),
                    ),
                    const SizedBox(height: 16),
                    Flexible(
                      child: ListView.separated(
                        shrinkWrap: true,
                        itemCount: AppLanguage.supportedLanguages.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 6),
                        itemBuilder: (context, index) {
                          final lang = AppLanguage.supportedLanguages[index];
                          final isSelected =
                              lang.code == _selectedLanguage.code;

                          return InkWell(
                            onTap: () {
                              Navigator.pop(context);
                              _changeLanguage(lang);
                            },
                            borderRadius: BorderRadius.circular(12),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 12,
                              ),
                              decoration: BoxDecoration(
                                color: isSelected
                                    ? const Color(0xFFF2C94C).withOpacity(0.18)
                                    : const Color(0xFF06294A),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: isSelected
                                      ? const Color(0xFFF2C94C)
                                      : Colors.white10,
                                  width: isSelected ? 1.5 : 1,
                                ),
                              ),
                              child: Row(
                                children: [
                                  Icon(
                                    isSelected
                                        ? Icons.radio_button_checked
                                        : Icons.radio_button_off,
                                    color: isSelected
                                        ? const Color(0xFFF2C94C)
                                        : Colors.white38,
                                    size: 20,
                                  ),
                                  const SizedBox(width: 14),
                                  Expanded(
                                    child: Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: [
                                        Text(
                                          lang.name,
                                          style: TextStyle(
                                            color: isSelected
                                                ? const Color(0xFFF2C94C)
                                                : Colors.white,
                                            fontSize: 15,
                                            fontWeight: isSelected
                                                ? FontWeight.bold
                                                : FontWeight.w500,
                                          ),
                                        ),
                                        Text(
                                          lang.nativeName,
                                          style: TextStyle(
                                            color: isSelected
                                                ? const Color(0xFFF2C94C)
                                                : Colors.white70,
                                            fontSize: 16,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  // ===========================================================================
  // API PERMISSION NOTICE DIALOG
  // ===========================================================================

  void _showApiDisabledDialog(String apiName) {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: const Color(0xFF0D385E),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
          title: Row(
            children: [
              const Icon(Icons.info_outline,
                  color: Color(0xFFF2C94C), size: 26),
              const SizedBox(width: 10),
              const Expanded(
                child: Text(
                  'Google Cloud Setup Notice',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Your API key is configured, but $apiName is unenabled or restricted on Google Cloud Console for project 283982159648.',
                style: const TextStyle(color: Colors.white70, fontSize: 13),
              ),
              const SizedBox(height: 12),
              const Text(
                'Steps to enable on Google Cloud Console:',
                style: TextStyle(
                  color: Color(0xFFF2C94C),
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                '1. Open Google Cloud Console\n2. APIs & Services > Library\n3. Enable "Cloud Speech-to-Text API" & "Cloud Translation API"\n4. In Credentials, ensure API key has access.',
                style: TextStyle(
                    color: Colors.white60, fontSize: 12, height: 1.4),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text(
                'Got It',
                style: TextStyle(
                  color: Color(0xFFF2C94C),
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  // ===========================================================================
  // BUILD METHOD & UI
  // ===========================================================================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF06294A),
      appBar: AppBar(
        backgroundColor: const Color(0xFF06294A),
        elevation: 0,
        leading: IconButton(
          onPressed: () => Navigator.pop(context),
          icon:
              const Icon(Icons.arrow_back, color: Color(0xFFF2C94C), size: 26),
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Legal Chat',
              style: TextStyle(
                color: Colors.white,
                fontSize: 19,
                fontWeight: FontWeight.bold,
              ),
            ),
            Row(
              children: [
                Container(
                  width: 8,
                  height: 8,
                  decoration: const BoxDecoration(
                    color: Color(0xFF4CAF50),
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 5),
                const Flexible(
                  child: Text(
                    'AI Legal Assistant Online',
                    style: TextStyle(color: Colors.white54, fontSize: 11),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ],
        ),
        actions: [
          // Dynamic Language Switcher Chip
          InkWell(
            onTap: _showLanguageDialog,
            borderRadius: BorderRadius.circular(20),
            child: Container(
              margin: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: const Color(0xFFF2C94C).withOpacity(0.15),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: const Color(0xFFF2C94C).withOpacity(0.4),
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.language,
                      color: Color(0xFFF2C94C), size: 16),
                  const SizedBox(width: 5),
                  Text(
                    _selectedLanguage.nativeName,
                    style: const TextStyle(
                      color: Color(0xFFF2C94C),
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const Icon(Icons.arrow_drop_down,
                      color: Color(0xFFF2C94C), size: 18),
                ],
              ),
            ),
          ),
          if (_authService.currentUserId != null)
            Builder(
              builder: (ctx) => IconButton(
                onPressed: () => Scaffold.of(ctx).openDrawer(),
                icon:
                    const Icon(Icons.history, color: Color(0xFFF2C94C), size: 24),
                tooltip: 'Chat History',
              ),
            ),
        ],
      ),
      drawer: _authService.currentUserId != null ? _buildDrawer() : null,
      body: Column(
        children: [
          if (_isRecording) _buildRecordingHeader(),
          if (_isProcessingVoice) _buildProcessingVoiceHeader(),
          if (_isTranslatingAll) _buildTranslatingAllHeader(),
          Expanded(
            child: ListView.builder(
              controller: _scrollController,
              padding:
                  const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              itemCount: _messages.length + (_isBotThinking ? 1 : 0),
              itemBuilder: (context, index) {
                if (index == _messages.length && _isBotThinking) {
                  return _buildThinkingBubble();
                }
                final msg = _messages[index];
                return _buildMessageBubble(msg);
              },
            ),
          ),
          _buildInputBar(),
        ],
      ),
    );
  }

  // ===========================================================================
  // RECORDING & PROCESSING BANNERS
  // ===========================================================================

  Widget _buildRecordingHeader() {
    final minutes = (_recordingSeconds ~/ 60).toString().padLeft(2, '0');
    final seconds = (_recordingSeconds % 60).toString().padLeft(2, '0');

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.redAccent.withOpacity(0.15),
        border: const Border(
          bottom: BorderSide(color: Colors.redAccent, width: 1),
        ),
      ),
      child: Row(
        children: [
          ScaleTransition(
            scale: _pulseAnimation,
            child: Container(
              width: 12,
              height: 12,
              decoration: const BoxDecoration(
                color: Colors.redAccent,
                shape: BoxShape.circle,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              'Listening in ${_selectedLanguage.name} (${_selectedLanguage.nativeName})... $minutes:$seconds',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          IconButton(
            onPressed: _cancelRecording,
            icon: const Icon(Icons.close, color: Colors.white70, size: 20),
            tooltip: 'Cancel',
            constraints: const BoxConstraints(),
            padding: EdgeInsets.zero,
          ),
        ],
      ),
    );
  }

  Widget _buildProcessingVoiceHeader() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: const Color(0xFFF2C94C).withOpacity(0.15),
        border: const Border(
          bottom: BorderSide(color: Color(0xFFF2C94C), width: 1),
        ),
      ),
      child: const Row(
        children: [
          SizedBox(
            width: 14,
            height: 14,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: Color(0xFFF2C94C),
            ),
          ),
          SizedBox(width: 12),
          Text(
            'Converting speech to text...',
            style: TextStyle(
              color: Color(0xFFF2C94C),
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTranslatingAllHeader() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: const Color(0xFFF2C94C).withOpacity(0.15),
        border: const Border(
          bottom: BorderSide(color: Color(0xFFF2C94C), width: 1),
        ),
      ),
      child: Row(
        children: [
          const SizedBox(
            width: 14,
            height: 14,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: Color(0xFFF2C94C),
            ),
          ),
          const SizedBox(width: 12),
          Text(
            'Translating chat into ${_selectedLanguage.name} (${_selectedLanguage.nativeName})...',
            style: const TextStyle(
              color: Color(0xFFF2C94C),
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  // ===========================================================================
  // INPUT BAR WITH MIC AND SEND
  // ===========================================================================

  Widget _buildInputBar() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: const BoxDecoration(
        color: Color(0xFF0D385E),
        border: Border(top: BorderSide(color: Colors.white10, width: 1)),
      ),
      child: SafeArea(
        top: false,
        child: Row(
          children: [
            // Microphone Button
            GestureDetector(
              onTap: _toggleRecording,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 300),
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: _isRecording
                      ? Colors.redAccent
                      : const Color(0xFFF2C94C).withOpacity(0.15),
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: _isRecording
                        ? Colors.red
                        : const Color(0xFFF2C94C).withOpacity(0.4),
                    width: _isRecording ? 2 : 1,
                  ),
                ),
                child: Icon(
                  _isRecording ? Icons.stop : Icons.mic,
                  color: _isRecording ? Colors.white : const Color(0xFFF2C94C),
                  size: 22,
                ),
              ),
            ),
            const SizedBox(width: 8),

            // Text Input Field
            Expanded(
              child: TextField(
                controller: _messageController,
                textDirection: _selectedLanguage.isRtl
                    ? TextDirection.rtl
                    : TextDirection.ltr,
                style: const TextStyle(color: Colors.white, fontSize: 14),
                decoration: InputDecoration(
                  hintText: _selectedLanguage.hintText,
                  hintStyle:
                      const TextStyle(color: Colors.white54, fontSize: 13),
                  filled: true,
                  fillColor: const Color(0xFF06294A),
                  contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16, vertical: 12),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(25),
                    borderSide: BorderSide.none,
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(25),
                    borderSide: const BorderSide(
                        color: Color(0xFFF2C94C), width: 1),
                  ),
                ),
                onSubmitted: (_) => _sendMessage(),
              ),
            ),
            const SizedBox(width: 8),

            // Send Button
            Container(
              width: 44,
              height: 44,
              decoration: const BoxDecoration(
                color: Color(0xFFF2C94C),
                shape: BoxShape.circle,
              ),
              child: IconButton(
                onPressed: _sendMessage,
                icon: const Icon(
                  Icons.send,
                  color: Color(0xFF06294A),
                  size: 20,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ===========================================================================
  // MESSAGE BUBBLE & CLEAN ACTIONS (No manual translate button)
  // ===========================================================================

  Widget _buildMessageBubble(ChatMessageModel msg) {
    final isBot = msg.isBot;
    final isRtl = _selectedLanguage.isRtl;

    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Row(
        mainAxisAlignment:
            isBot ? MainAxisAlignment.start : MainAxisAlignment.end,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (isBot) ...[
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: const Color(0xFFF2C94C).withOpacity(0.15),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.balance,
                  color: Color(0xFFF2C94C), size: 16),
            ),
            const SizedBox(width: 8),
          ],
          Flexible(
            child: Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color:
                    isBot ? const Color(0xFF0D385E) : const Color(0xFFF2C94C),
                borderRadius: BorderRadius.only(
                  topLeft: const Radius.circular(16),
                  topRight: const Radius.circular(16),
                  bottomLeft: isBot ? Radius.zero : const Radius.circular(16),
                  bottomRight:
                      isBot ? const Radius.circular(16) : Radius.zero,
                ),
                border: isBot ? Border.all(color: Colors.white10) : null,
              ),
              child: Column(
                crossAxisAlignment:
                    isBot ? CrossAxisAlignment.start : CrossAxisAlignment.end,
                children: [
                  // Message Text
                  Text(
                    msg.text,
                    textDirection:
                        isRtl ? TextDirection.rtl : TextDirection.ltr,
                    style: TextStyle(
                      color:
                          isBot ? Colors.white : const Color(0xFF06294A),
                      fontSize: 14,
                      height: 1.4,
                    ),
                  ),

                  // Source references (bot messages only)
                  if (isBot && msg.sources.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    const Divider(color: Colors.white12, height: 1),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Icon(Icons.source, size: 13, color: Colors.white38),
                        const SizedBox(width: 4),
                        Text(
                          'Sources (${msg.sources.length})',
                          style: const TextStyle(
                            color: Colors.white38,
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: msg.sources.asMap().entries.map((entry) {
                        final idx = entry.key;
                        final source = entry.value;
                        final label = source['section']?.toString().isNotEmpty == true
                            ? source['section']
                            : source['title'] ?? 'Source ${idx + 1}';
                        return InkWell(
                          onTap: () => _showSourceDetail(source),
                          borderRadius: BorderRadius.circular(8),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF2C94C).withOpacity(0.12),
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(
                                color: const Color(0xFFF2C94C).withOpacity(0.3),
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.link,
                                  size: 12,
                                  color: Color(0xFFF2C94C),
                                ),
                                const SizedBox(width: 4),
                                Flexible(
                                  child: Text(
                                    label,
                                    style: const TextStyle(
                                      color: Color(0xFFF2C94C),
                                      fontSize: 11,
                                      fontWeight: FontWeight.w500,
                                    ),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ],

                  const SizedBox(height: 6),

                  // Bottom metadata bar: Copy + Time
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Copy button
                      InkWell(
                        onTap: () {
                          Clipboard.setData(ClipboardData(text: msg.text));
                          _showSnackBar('Message copied to clipboard');
                        },
                        child: Icon(
                          Icons.copy,
                          size: 12,
                          color: isBot
                              ? Colors.white38
                              : const Color(0xFF06294A).withOpacity(0.5),
                        ),
                      ),
                      const SizedBox(width: 8),

                      // Time stamp
                      Text(
                        '${msg.timestamp.hour == 0 ? 12 : (msg.timestamp.hour > 12 ? msg.timestamp.hour - 12 : msg.timestamp.hour)}:${msg.timestamp.minute.toString().padLeft(2, '0')} ${msg.timestamp.hour >= 12 ? 'PM' : 'AM'}',
                        style: TextStyle(
                          color: isBot
                              ? Colors.white38
                              : const Color(0xFF06294A).withOpacity(0.6),
                          fontSize: 10,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          if (!isBot) const SizedBox(width: 8),
        ],
      ),
    );
  }

  void _showSourceDetail(Map<String, dynamic> source) {
    final docType = source['docType'] ?? '';
    final document = source['document'] ?? '';
    final section = source['section'] ?? '';
    final title = source['title'] ?? '';
    final excerpt = source['excerpt'] ?? '';
    final court = source['court'] ?? '';
    final caseTitle = source['caseTitle'] ?? '';
    final page = source['page'] ?? 1;
    final score = source['score'] ?? 0.0;

    final isCase = docType == 'case';

    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF0D385E),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      isScrollControlled: true,
      builder: (context) {
        return DraggableScrollableSheet(
          initialChildSize: 0.55,
          minChildSize: 0.3,
          maxChildSize: 0.85,
          expand: false,
          builder: (context, scrollController) {
            return SingleChildScrollView(
              controller: scrollController,
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Handle bar
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      margin: const EdgeInsets.only(bottom: 16),
                      decoration: BoxDecoration(
                        color: Colors.white24,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),

                  // Header
                  Row(
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: const Color(0xFFF2C94C).withOpacity(0.15),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Icon(
                          isCase ? Icons.gavel : Icons.menu_book,
                          color: const Color(0xFFF2C94C),
                          size: 22,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              isCase ? 'Case Law' : 'Statute',
                              style: const TextStyle(
                                color: Color(0xFFF2C94C),
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              title.isNotEmpty ? title : document,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // Info chips
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      if (document.isNotEmpty)
                        _sourceChip(Icons.description, document),
                      if (section.isNotEmpty)
                        _sourceChip(Icons.bookmark, section),
                      if (court.isNotEmpty)
                        _sourceChip(Icons.account_balance, court),
                      if (caseTitle.isNotEmpty && caseTitle != title)
                        _sourceChip(Icons.gavel, caseTitle),
                      _sourceChip(Icons.pages, 'Page $page'),
                      _sourceChip(
                        Icons.speed,
                        'Relevance: ${(score * 100).toStringAsFixed(1)}%',
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // Excerpt
                  const Text(
                    'Relevant Excerpt',
                    style: TextStyle(
                      color: Color(0xFFF2C94C),
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: const Color(0xFF06294A),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.white10),
                    ),
                    child: Text(
                      excerpt.isNotEmpty ? excerpt : 'No excerpt available.',
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 13,
                        height: 1.5,
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget _sourceChip(IconData icon, String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: const Color(0xFF06294A),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.white10),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: Colors.white54),
          const SizedBox(width: 5),
          Flexible(
            child: Text(
              label,
              style: const TextStyle(color: Colors.white60, fontSize: 11),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildThinkingBubble() {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: const Color(0xFFF2C94C).withOpacity(0.15),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.balance,
                color: Color(0xFFF2C94C), size: 16),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: const Color(0xFF0D385E),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.white10),
            ),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox(
                  width: 14,
                  height: 14,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Color(0xFFF2C94C),
                  ),
                ),
                SizedBox(width: 10),
                Text(
                  'Legal Assistant is analyzing...',
                  style: TextStyle(color: Colors.white60, fontSize: 12),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ===========================================================================
  // DRAWER
  // ===========================================================================

  Widget _buildDrawer() {
    return Drawer(
      backgroundColor: const Color(0xFF06294A),
      child: SafeArea(
        child: Column(
          children: [
            Container(
              width: double.infinity,
              padding:
                  const EdgeInsets.symmetric(vertical: 25, horizontal: 20),
              decoration: const BoxDecoration(color: Color(0xFF0D385E)),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 45,
                        height: 45,
                        decoration: BoxDecoration(
                          color: const Color(0xFFF2C94C).withOpacity(0.15),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.history,
                            color: Color(0xFFF2C94C), size: 24),
                      ),
                      const SizedBox(width: 12),
                      const Text(
                        'Chat History',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Your previous legal conversations',
                    style: TextStyle(color: Colors.white60, fontSize: 13),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 15),
              child: SizedBox(
                width: double.infinity,
                height: 46,
                child: ElevatedButton.icon(
                  onPressed: () {
                    Navigator.pop(context);
                    _startNewChat();
                  },
                  icon: const Icon(Icons.add, size: 20),
                  label: const Text(
                    'New Chat',
                    style: TextStyle(
                        fontSize: 14, fontWeight: FontWeight.w600),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFF2C94C),
                    foregroundColor: const Color(0xFF06294A),
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 15),
            Expanded(
              child: ListView.builder(
                padding: const EdgeInsets.symmetric(horizontal: 10),
                itemCount: _chatHistory.length,
                itemBuilder: (context, index) {
                  final chat = _chatHistory[index];
                  return Container(
                    margin: const EdgeInsets.only(bottom: 6),
                    child: ListTile(
                      onTap: () {
                        Navigator.pop(context);
                        _loadMessagesForSession(chat.id);
                      },
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      tileColor: _currentSessionId == chat.id 
                          ? const Color(0xFFF2C94C).withOpacity(0.2)
                          : const Color(0xFF0D385E),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 15,
                        vertical: 8,
                      ),
                      leading: Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: const Color(0xFFF2C94C).withOpacity(0.12),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(
                          Icons.chat_outlined,
                          color: Color(0xFFF2C94C),
                          size: 20,
                        ),
                      ),
                      title: Text(
                        chat.title,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      subtitle: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const SizedBox(height: 4),
                          Text(
                            chat.preview,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.white54,
                              fontSize: 12,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            '${chat.updatedAt.month}/${chat.updatedAt.day}/${chat.updatedAt.year}',
                            style: const TextStyle(
                              color: Colors.white38,
                              fontSize: 10,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
