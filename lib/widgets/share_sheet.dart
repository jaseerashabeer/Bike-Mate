import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../constants.dart';

/// A bottom-sheet share dialog styled like Android's native "Share via"
/// sheet: a grid of app icons (WhatsApp, Telegram, Facebook, X, Email,
/// SMS) plus a "Copy link" row, instead of a plain placeholder toast.
///
/// Needs `url_launcher` in pubspec.yaml:
///   dependencies:
///     url_launcher: ^6.2.0
class ShareSheet {
  static Future<void> show(
    BuildContext context, {
    required String title,
    required String url,
    String? text,
  }) {
    return showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => _ShareSheetContent(title: title, url: url, text: text),
    );
  }
}

class _ShareTarget {
  final String label;
  final IconData icon;
  final Color color;
  final Uri Function(String url, String text) buildUri;

  const _ShareTarget({
    required this.label,
    required this.icon,
    required this.color,
    required this.buildUri,
  });
}

final List<_ShareTarget> _shareTargets = [
  _ShareTarget(
    label: "WhatsApp",
    icon: Icons.chat,
    color: const Color(0xFF25D366),
    buildUri: (url, text) => Uri.parse(
        "https://wa.me/?text=${Uri.encodeComponent("$text $url")}"),
  ),
  _ShareTarget(
    label: "Telegram",
    icon: Icons.send_rounded,
    color: const Color(0xFF229ED9),
    buildUri: (url, text) => Uri.parse(
        "https://t.me/share/url?url=${Uri.encodeComponent(url)}&text=${Uri.encodeComponent(text)}"),
  ),
  _ShareTarget(
    label: "Facebook",
    icon: Icons.facebook,
    color: const Color(0xFF1877F2),
    buildUri: (url, text) => Uri.parse(
        "https://www.facebook.com/sharer/sharer.php?u=${Uri.encodeComponent(url)}"),
  ),
  _ShareTarget(
    label: "X",
    icon: Icons.alternate_email_rounded,
    color: Colors.black,
    buildUri: (url, text) => Uri.parse(
        "https://twitter.com/intent/tweet?text=${Uri.encodeComponent(text)}&url=${Uri.encodeComponent(url)}"),
  ),
  _ShareTarget(
    label: "Email",
    icon: Icons.email_rounded,
    color: const Color(0xFFEA4335),
    buildUri: (url, text) => Uri(
      scheme: "mailto",
      path: "",
      queryParameters: {"subject": text, "body": "$text\n\n$url"},
    ),
  ),
  _ShareTarget(
    label: "Messages",
    icon: Icons.sms_rounded,
    color: const Color(0xFF34B7F1),
    buildUri: (url, text) =>
        Uri.parse("sms:?body=${Uri.encodeComponent("$text $url")}"),
  ),
];

class _ShareSheetContent extends StatefulWidget {
  final String title;
  final String url;
  final String? text;

  const _ShareSheetContent({
    required this.title,
    required this.url,
    this.text,
  });

  @override
  State<_ShareSheetContent> createState() => _ShareSheetContentState();
}

class _ShareSheetContentState extends State<_ShareSheetContent> {
  bool _copied = false;

  String get _text => widget.text ?? widget.title;

  Future<void> _openTarget(_ShareTarget target) async {
    final uri = target.buildUri(widget.url, _text);
    try {
      final launched =
          await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!launched && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Couldn't open ${target.label}")),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Couldn't open ${target.label}")),
        );
      }
    }
    if (mounted) Navigator.pop(context);
  }

  Future<void> _copyLink() async {
    await Clipboard.setData(ClipboardData(text: widget.url));
    setState(() => _copied = true);
    await Future.delayed(const Duration(milliseconds: 700));
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final brand = const Color(AppConstants.brandPurple);
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 20),
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // drag handle, like the native Android sheet
              Container(
                width: 40,
                height: 4,
                margin: const EdgeInsets.only(bottom: 14),
                decoration: BoxDecoration(
                  color: Colors.black12,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  "Share via",
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: Colors.black.withOpacity(0.55),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              GridView.count(
                crossAxisCount: 4,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                mainAxisSpacing: 12,
                crossAxisSpacing: 4,
                childAspectRatio: 0.78,
                children: _shareTargets
                    .map((t) => _ShareIcon(target: t, onTap: () => _openTarget(t)))
                    .toList(),
              ),
              const SizedBox(height: 8),
              const Divider(height: 24),
              InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: _copyLink,
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
                  child: Row(
                    children: [
                      Container(
                        width: 42,
                        height: 42,
                        decoration: BoxDecoration(
                          color: brand.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(21),
                        ),
                        child: Icon(
                          _copied ? Icons.check_rounded : Icons.link_rounded,
                          color: brand,
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Text(
                          _copied ? "Link copied!" : "Copy link",
                          style: const TextStyle(
                              fontWeight: FontWeight.w700, fontSize: 14.5),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 6),
              SizedBox(
                width: double.infinity,
                child: TextButton(
                  onPressed: () => Navigator.pop(context),
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                  child: const Text("Cancel",
                      style: TextStyle(fontWeight: FontWeight.w700)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ShareIcon extends StatelessWidget {
  final _ShareTarget target;
  final VoidCallback onTap;

  const _ShareIcon({required this.target, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: target.color,
              shape: BoxShape.circle,
            ),
            child: Icon(target.icon, color: Colors.white, size: 24),
          ),
          const SizedBox(height: 6),
          Text(
            target.label,
            style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}
