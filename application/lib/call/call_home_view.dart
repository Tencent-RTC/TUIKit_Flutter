import 'package:flutter/material.dart';
import 'package:tencent_calls_uikit/tencent_calls_uikit.dart' as call;
import '../common/app_strings.dart';

class CallHomeView extends StatefulWidget {
  const CallHomeView({super.key});

  @override
  State<CallHomeView> createState() => _CallHomeViewState();
}

class _CallHomeViewState extends State<CallHomeView> {
  final _callee = TextEditingController();
  bool _audio = true;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _callee.dispose();
    super.dispose();
  }

  Future<void> _startCall() async {
    final ids = _callee.text.split(',').map((value) => value.trim()).where((value) => value.isNotEmpty).toList();
    if (ids.isEmpty) {
      setState(() => _error = 'emptyCallee');
      return;
    }
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      _busy = true;
      _error = null;
    });
    final result = await call.TUICallKit.instance.calls(
      ids,
      _audio ? call.CallMediaType.audio : call.CallMediaType.video,
    );
    if (!mounted) return;
    setState(() {
      _busy = false;
      if (!result.isSuccess) _error = result.errorMessage ?? '${result.errorCode}';
    });
  }

  Widget _typeButton(BuildContext context, {required bool audio}) {
    final selected = _audio == audio;
    return GestureDetector(
      onTap: () => setState(() => _audio = audio),
      child: Container(
        height: 48,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: selected ? const Color(0xff006EFF) : const Color(0xffe5e7ee), width: selected ? 1.5 : 1),
        ),
        alignment: Alignment.center,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(audio ? Icons.call_outlined : Icons.videocam_outlined, size: 20, color: selected ? const Color(0xff006EFF) : const Color(0xff67686f)),
            const SizedBox(width: 8),
            Text(
              AppStrings.of(context, audio ? 'audioCall' : 'videoCall'),
              style: TextStyle(fontSize: 15, color: selected ? const Color(0xff006EFF) : const Color(0xff67686f)),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    String t(String key) => AppStrings.of(context, key);
    return Scaffold(
      backgroundColor: const Color(0xffebedf5),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(t('call'), style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w600, color: Color(0xff171822))),
              const SizedBox(height: 24),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12)),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(t('calleeId'), style: const TextStyle(fontSize: 14, color: Color(0xff67686f))),
                    TextField(
                      controller: _callee,
                      textInputAction: TextInputAction.done,
                      decoration: InputDecoration(hintText: t('calleeHint'), border: InputBorder.none),
                      onSubmitted: (_) => _startCall(),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              Text(t('mediaType'), style: const TextStyle(fontSize: 14, color: Color(0xff67686f))),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(child: _typeButton(context, audio: true)),
                  const SizedBox(width: 12),
                  Expanded(child: _typeButton(context, audio: false)),
                ],
              ),
              if (_error != null)
                Padding(
                  padding: const EdgeInsets.only(top: 16),
                  child: Text(t(_error!), style: const TextStyle(color: Color(0xffD44A4A))),
                ),
              const SizedBox(height: 32),
              FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xff006EFF),
                  foregroundColor: Colors.white,
                  minimumSize: const Size.fromHeight(52),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
                onPressed: _busy ? null : _startCall,
                child: _busy
                    ? const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                    : Text(t('startCall'), style: const TextStyle(fontSize: 17)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
