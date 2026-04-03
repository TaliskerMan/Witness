import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:file_selector/file_selector.dart';
import '../app_state.dart';
import 'about_screen.dart'; // Rule 017: imported to allow pushing AboutScreen from AppBar

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  int _currentParentId = 0;
  List<int> _breadcrumbs = [0];
  List<Map<String, dynamic>> _nodes = [];
  bool _isLoading = true;
  int _usedBytes = 0;
  int? _maxBytes;

  String _formatBytes(int bytes) {
    if (bytes >= 1024 * 1024 * 1024) return '${(bytes / (1024.0 * 1024 * 1024)).toStringAsFixed(1)} GB';
    return '${(bytes / (1024.0 * 1024)).toStringAsFixed(1)} MB';
  }

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  Future<void> _refresh() async {
    setState(() => _isLoading = true);
    final state = context.read<AppState>();
    try {
      final nodes = await state.vaultManager.listNodes(_currentParentId);
      final used = await state.vaultManager.usedBytes();
      final max = await state.vaultManager.maxBytes();
      setState(() {
        _nodes = nodes;
        _usedBytes = used;
        _maxBytes = max;
        _isLoading = false;
      });
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Error reading vault: $e")));
      setState(() => _isLoading = false);
    }
  }

  Future<void> _addFile() async {
    final state = context.read<AppState>();
    const XTypeGroup typeGroup = XTypeGroup(label: 'All Files');
    final XFile? file = await openFile(acceptedTypeGroups: <XTypeGroup>[typeGroup]);
    
    if (file != null) {
      setState(() => _isLoading = true);
      try {
        await state.vaultManager.addFile(file.path, _currentParentId);
        await _refresh();
      } catch (e) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Failed to encrypt file: $e")));
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _createFolder() async {
    String folderName = "";
    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text("New Secure Folder"),
        content: TextField(
          autofocus: true,
          decoration: const InputDecoration(hintText: "Folder Name"),
          onChanged: (val) => folderName = val,
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(), child: const Text("Cancel")),
          ElevatedButton(
            onPressed: () {
              Navigator.of(ctx).pop();
            }, 
            child: const Text("Create")
          ),
        ],
      )
    );

    if (folderName.isNotEmpty) {
      setState(() => _isLoading = true);
      final state = context.read<AppState>();
      try {
        await state.vaultManager.createFolder(folderName, _currentParentId);
        await _refresh();
      } catch (e) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Failed to create folder: $e")));
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _extractFile(Map<String, dynamic> node) async {
    final state = context.read<AppState>();
    final saveLocation = await getSaveLocation(suggestedName: node['name']);
    if (saveLocation != null) {
      try {
        await state.vaultManager.extractFile(node['id'], saveLocation.path.replaceAll("/${node['name']}", ""));
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("File securely extracted!")));
      } catch (e) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Extraction failed: $e")));
      }
    }
  }

  void _navigateUp() {
    if (_breadcrumbs.length > 1) {
      _breadcrumbs.removeLast();
      _currentParentId = _breadcrumbs.last;
      _refresh();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Holf - Storage Vault'),
        leading: _breadcrumbs.length > 1 
          ? IconButton(icon: const Icon(Icons.arrow_upward), onPressed: _navigateUp) 
          : Padding(
              padding: const EdgeInsets.all(12.0),
              child: Image.asset('data/Holf.png'),
            ),
        actions: [
          // Rule 017: Added navigation to the About screen (Rule 016) via an info icon
          IconButton(
            icon: const Icon(Icons.info_outline),
            tooltip: 'About',
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (context) => const AboutScreen()),
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.lock_outline),
            tooltip: 'Lock Vault',
            onPressed: () {
              context.read<AppState>().lockVault();
            },
          ),
        ],
      ),
      body: Column(
        children: [
          // ── Capacity Banner ──────────────────────────────────────────
          if (_maxBytes != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Used: ${_formatBytes(_usedBytes)}', style: const TextStyle(fontSize: 12)),
                      Text('Limit: ${_formatBytes(_maxBytes!)}', style: const TextStyle(fontSize: 12, color: Colors.grey)),
                    ],
                  ),
                  const SizedBox(height: 4),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      value: (_maxBytes! > 0) ? (_usedBytes / _maxBytes!).clamp(0.0, 1.0) : 0.0,
                      minHeight: 6,
                      backgroundColor: Colors.grey.shade300,
                      valueColor: AlwaysStoppedAnimation<Color>(
                        (_usedBytes / _maxBytes!) > 0.9 ? Colors.redAccent : Theme.of(context).colorScheme.primary,
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                ],
              ),
            ),
          Expanded(
            child: _isLoading
              ? const Center(child: CircularProgressIndicator())
              : _nodes.isEmpty
                ? const Center(child: Text("Folder is empty. Securely inject files below.", style: TextStyle(color: Colors.grey)))
                : ListView.builder(
                    itemCount: _nodes.length,
                    itemBuilder: (ctx, idx) {
                      final node = _nodes[idx];
                      final isFolder = node['is_folder'] as bool;
                      final sizeMB = (node['size'] / (1024 * 1024)).toStringAsFixed(2);
                      
                      return ListTile(
                        leading: Icon(isFolder ? Icons.folder : Icons.insert_drive_file, color: isFolder ? Colors.amber : Colors.blueGrey),
                        title: Text(node['name']),
                        subtitle: isFolder ? null : Text('$sizeMB MB'),
                        trailing: isFolder 
                          ? const Icon(Icons.chevron_right) 
                          : PopupMenuButton<String>(
                              onSelected: (val) {
                                if (val == 'extract') _extractFile(node);
                              },
                              itemBuilder: (ctx) => [
                                const PopupMenuItem(value: 'extract', child: Text("Extract to Disk")),
                              ],
                            ),
                        onTap: () {
                          if (isFolder) {
                            _breadcrumbs.add(node['id']);
                            _currentParentId = node['id'];
                            _refresh();
                          }
                        },
                      );
                    },
                  ),
          ),
        ],
      ),
      floatingActionButton: Column(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          FloatingActionButton(
            heroTag: "btn1",
            onPressed: _createFolder,
            backgroundColor: Theme.of(context).colorScheme.surface,
            child: const Icon(Icons.create_new_folder),
          ),
          const SizedBox(height: 16),
          FloatingActionButton.extended(
            heroTag: "btn2",
            onPressed: _addFile,
            backgroundColor: Theme.of(context).colorScheme.primary,
            icon: const Icon(Icons.add, color: Colors.white),
            label: const Text("Add Secure File", style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }
}
