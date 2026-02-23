import 'dart:io';
import 'dart:typed_data';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:open_filex/open_filex.dart';
import 'package:path_provider/path_provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class VedioUploadScreen extends StatefulWidget {
  const VedioUploadScreen({super.key});

  @override
  State<VedioUploadScreen> createState() => _VedioUploadScreenState();
}

class _VedioUploadScreenState extends State<VedioUploadScreen> {
  final supabase = Supabase.instance.client;
  List<FileObject> allFiles = [];
  bool isLoading = false;
  bool isUploading = false;

  String? currentPath;

  @override
  void initState() {
    super.initState();
    _fetchFiles();
  }

  /// ---------------- Fetch Files ---------------- ///
  Future<void> _fetchFiles() async {
    setState(() => isLoading = true);
    try {
      final response = await supabase.storage
          .from("data")
          .list(path: currentPath ?? '');

      setState(() {
        allFiles = response.where((f) => f.name != '.placeholder').toList();
      });
    } catch (e) {
      mySnackBar(message: "Fetch failed: $e", backgroundColor: Colors.red);
    } finally {
      setState(() => isLoading = false);
    }
  }

  /// ---------------- Navigation ---------------- ///
  void _enterFolder(String folderName) {
    setState(() {
      currentPath = currentPath == null
          ? folderName
          : "$currentPath/$folderName";
    });
    _fetchFiles();
  }

  void _goBack() {
    if (currentPath == null) return;
    setState(() {
      List<String> parts = currentPath!.split('/');
      parts.removeLast();
      currentPath = parts.isEmpty ? null : parts.join('/');
    });
    _fetchFiles();
  }

  /// ---------------- Upload ---------------- ///
  Future<void> _uploadFiles() async {
    FilePickerResult? result = await FilePicker.platform.pickFiles(
      allowMultiple: true,
      type: FileType.video,
    );

    if (result == null || result.files.isEmpty) return;

    setState(() => isUploading = true);

    try {
      for (var pickedFile in result.files) {
        File file = File(pickedFile.path!);

        String uploadPath = currentPath != null
            ? "$currentPath/${pickedFile.name}"
            : pickedFile.name;

        await supabase.storage.from("data").upload(uploadPath, file);
      }

      mySnackBar(message: "Upload Successful", backgroundColor: Colors.green);

      _fetchFiles();
    } catch (e) {
      mySnackBar(message: "Upload failed: $e", backgroundColor: Colors.red);
    } finally {
      setState(() => isUploading = false);
    }
  }

  /// ---------------- Delete ---------------- ///
  Future<void> _handleDelete(FileObject item) async {
    final bool isFolder = item.id == null;
    final String name = item.name;

    bool? confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: Text("Delete ${isFolder ? 'Folder' : 'File'}?"),
        content: Text(
          "Are you sure you want to delete '$name'?"
          "${isFolder ? '\nThis will delete all contents inside.' : ''}",
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text("Cancel"),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text("Delete", style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    setState(() => isLoading = true);

    try {
      final fullPath = currentPath != null ? "$currentPath/$name" : name;

      if (isFolder) {
        final contents = await supabase.storage
            .from("data")
            .list(path: fullPath);

        if (contents.isNotEmpty) {
          final toDelete = contents.map((f) => "$fullPath/${f.name}").toList();
          await supabase.storage.from("data").remove(toDelete);
        }

        await supabase.storage.from("data").remove(["$fullPath/.placeholder"]);
      } else {
        await supabase.storage.from("data").remove([fullPath]);
      }

      mySnackBar(
        message: "Deleted successfully",
        backgroundColor: Colors.green,
      );

      _fetchFiles();
    } catch (e) {
      mySnackBar(message: "Delete failed: $e", backgroundColor: Colors.red);
    } finally {
      setState(() => isLoading = false);
    }
  }

  /// ---------------- Download & Open ---------------- ///
  Future<void> _downloadAndOpen(String name) async {
    setState(() => isLoading = true);

    try {
      final fullPath = currentPath != null ? "$currentPath/$name" : name;

      final tempDir = await getTemporaryDirectory();
      final localFile = File("${tempDir.path}/$name");

      final data = await supabase.storage.from("data").download(fullPath);

      await localFile.writeAsBytes(data);
      await OpenFilex.open(localFile.path);
    } catch (e) {
      mySnackBar(
        message: "Error opening video: $e",
        backgroundColor: Colors.red,
      );
    } finally {
      setState(() => isLoading = false);
    }
  }

  /// ---------------- Rename ---------------- ///
  Future<void> renameVideo(FileObject item) async {
    final controller = TextEditingController(text: item.name);

    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text("Rename"),
        content: TextField(
          controller: controller,
          decoration: const InputDecoration(hintText: "New Name"),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("Cancel"),
          ),
          ElevatedButton(
            onPressed: () async {
              String newName = controller.text.trim();
              if (newName.isEmpty) return;

              Navigator.pop(context);
              setState(() => isLoading = true);

              try {
                final oldPath = currentPath != null
                    ? "$currentPath/${item.name}"
                    : item.name;

                final newPath = currentPath != null
                    ? "$currentPath/$newName"
                    : newName;

                await supabase.storage.from('data').copy(oldPath, newPath);

                await supabase.storage.from('data').remove([oldPath]);

                mySnackBar(
                  message: "Renamed successfully ✅",
                  backgroundColor: Colors.green,
                );

                _fetchFiles();
              } catch (e) {
                mySnackBar(
                  message: "Rename failed: $e",
                  backgroundColor: Colors.red,
                );
              } finally {
                setState(() => isLoading = false);
              }
            },
            child: const Text("Rename"),
          ),
        ],
      ),
    );
  }

  /// ---------------- Create Folder ---------------- ///
  void showCreateFolderDialog() {
    final controller = TextEditingController();

    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text("New Folder"),
        content: TextField(
          controller: controller,
          decoration: const InputDecoration(hintText: "Folder Name"),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("Cancel"),
          ),
          ElevatedButton(
            onPressed: () async {
              String name = controller.text.trim();
              if (name.isEmpty) return;

              String path = currentPath != null ? "$currentPath/$name" : name;

              await supabase.storage
                  .from('data')
                  .uploadBinary('$path/.placeholder', Uint8List(0));

              Navigator.pop(context);
              _fetchFiles();
            },
            child: const Text("Create"),
          ),
        ],
      ),
    );
  }

  void mySnackBar({required String message, Color? backgroundColor}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: backgroundColor),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(currentPath ?? "Video Library"),
        backgroundColor: Colors.blueAccent,
        leading: currentPath != null
            ? IconButton(icon: const Icon(Icons.arrow_back), onPressed: _goBack)
            : IconButton(
                icon: const Icon(Icons.arrow_back),
                onPressed: () => Navigator.pushReplacementNamed(context, '/'),
              ),
        actions: [
          IconButton(
            icon: const Icon(Icons.create_new_folder),
            onPressed: showCreateFolderDialog,
          ),
          IconButton(icon: const Icon(Icons.refresh), onPressed: _fetchFiles),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _uploadFiles,
        backgroundColor: Colors.blueAccent,
        icon: isUploading
            ? const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  color: Colors.white,
                  strokeWidth: 2,
                ),
              )
            : const Icon(Icons.video_call),
        label: Text(
          isUploading
              ? "Uploading..."
              : "Upload to ${currentPath?.split('/').last ?? 'Library'}",
        ),
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : allFiles.isEmpty
          ? const Center(child: Text("Folder is empty"))
          : ListView.separated(
              padding: const EdgeInsets.only(bottom: 100),
              itemCount: allFiles.length,
              separatorBuilder: (_, __) => const Divider(height: 1),
              itemBuilder: (context, index) {
                final item = allFiles[index];
                final bool isFolder = item.id == null;

                return ListTile(
                  onTap: () => isFolder
                      ? _enterFolder(item.name)
                      : _downloadAndOpen(item.name),
                  leading: Icon(
                    isFolder ? Icons.folder : Icons.video_library,
                    color: isFolder ? Colors.orange : Colors.blue,
                    size: 32,
                  ),
                  title: Text(
                    item.name,
                    style: TextStyle(
                      fontWeight: isFolder
                          ? FontWeight.bold
                          : FontWeight.normal,
                    ),
                  ),
                  subtitle: isFolder
                      ? const Text("Directory")
                      : Text("${(item.metadata?['size'] ?? 0) ~/ 1024} KB"),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.edit, color: Colors.blue),
                        onPressed: () => renameVideo(item),
                      ),
                      IconButton(
                        icon: const Icon(
                          Icons.delete_outline,
                          color: Colors.redAccent,
                        ),
                        onPressed: () => _handleDelete(item),
                      ),
                    ],
                  ),
                );
              },
            ),
    );
  }
}
