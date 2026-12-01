import 'package:flutter/material.dart';
import '../../core/platform/launcher_channel.dart';
import '../../core/theme/nova_theme.dart';

class AppDrawerSheet extends StatefulWidget {
  final LauncherChannel channel;

  const AppDrawerSheet({super.key, required this.channel});

  @override
  State<AppDrawerSheet> createState() => _AppDrawerSheetState();
}

class _AppDrawerSheetState extends State<AppDrawerSheet> {
  List<InstalledApp> _apps = const [];
  String _query = '';
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadApps();
  }

  Future<void> _loadApps() async {
    final list = await widget.channel.getInstalledApps();
    if (!mounted) return;
    setState(() {
      _apps = list;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final filtered = _query.isEmpty
        ? _apps
        : _apps
            .where((a) =>
                a.name.toLowerCase().contains(_query.toLowerCase()) ||
                a.packageName.toLowerCase().contains(_query.toLowerCase()))
            .toList();

    return Dialog(
      backgroundColor: NovaColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(22),
        side: const BorderSide(color: NovaColors.border),
      ),
      child: SizedBox(
        width: 760,
        height: 480,
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            children: [
              Row(
                children: [
                  const Icon(Icons.apps_rounded, color: NovaColors.cyan),
                  const SizedBox(width: 10),
                  const Text(
                    'Installed Android Apps',
                    style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
                  ),
                  const Spacer(),
                  OutlinedButton.icon(
                    onPressed: () {
                      Navigator.of(context).pop();
                      widget.channel.openAndroidSettings();
                    },
                    icon: const Icon(Icons.settings_applications, size: 18),
                    label: const Text('Android Settings'),
                  ),
                  const SizedBox(width: 8),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              TextField(
                onChanged: (v) => setState(() => _query = v.trim()),
                decoration: const InputDecoration(
                  prefixIcon: Icon(Icons.search_rounded, size: 20),
                  hintText: 'Search apps (e.g. Spacedesk, Settings)...',
                  isDense: true,
                ),
              ),
              const SizedBox(height: 14),
              Expanded(
                child: _loading
                    ? const Center(child: CircularProgressIndicator())
                    : filtered.isEmpty
                        ? const Center(
                            child: Text(
                              'No matching apps found',
                              style: TextStyle(color: NovaColors.textMuted),
                            ),
                          )
                        : GridView.builder(
                            itemCount: filtered.length,
                            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: 6,
                              mainAxisSpacing: 12,
                              crossAxisSpacing: 12,
                              childAspectRatio: 0.92,
                            ),
                            itemBuilder: (context, index) {
                              final app = filtered[index];
                              return InkWell(
                                borderRadius: BorderRadius.circular(14),
                                onTap: () {
                                  Navigator.of(context).pop();
                                  widget.channel.launchApp(app.packageName);
                                },
                                child: Container(
                                  padding: const EdgeInsets.all(8),
                                  decoration: BoxDecoration(
                                    color: NovaColors.surfaceAlt,
                                    borderRadius: BorderRadius.circular(14),
                                    border: Border.all(color: NovaColors.border),
                                  ),
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      if (app.icon != null)
                                        Image.memory(
                                          app.icon!,
                                          width: 40,
                                          height: 40,
                                          filterQuality: FilterQuality.medium,
                                        )
                                      else
                                        const Icon(Icons.android_rounded, size: 40),
                                      const SizedBox(height: 8),
                                      Text(
                                        app.name,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        textAlign: TextAlign.center,
                                        style: const TextStyle(fontSize: 11.5),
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
      ),
    );
  }
}
