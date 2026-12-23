import 'package:material_ui/material_ui.dart';

import 'theme.dart';

/// First-run form for pointing the app at a Supabase project.
class ConnectPage extends StatefulWidget {
  final String url, publicKey, error;
  final void Function(String url, String key) connect;
  const ConnectPage({
    required this.url,
    required this.publicKey,
    required this.error,
    required this.connect,
    super.key,
  });
  @override
  State<ConnectPage> createState() => _ConnectPage();
}

class _ConnectPage extends State<ConnectPage> {
  late String url = widget.url, key = widget.publicKey;
  @override
  Widget build(BuildContext context) => Scaffold(
    body: Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Brand(),
              const SizedBox(height: 24),
              const Text(
                'Connect your own Supabase project. Only use values from your dashboard.',
              ),
              const SizedBox(height: 20),
              TextFormField(
                initialValue: url,
                decoration: const InputDecoration(labelText: 'Project URL'),
                onChanged: (v) => url = v.trim(),
              ),
              const SizedBox(height: 12),
              TextFormField(
                initialValue: key,
                decoration: const InputDecoration(labelText: 'Publishable key'),
                onChanged: (v) => key = v.trim(),
              ),
              Text(widget.error),
              FilledButton(
                onPressed: () => widget.connect(url, key),
                child: const Text('Connect'),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
