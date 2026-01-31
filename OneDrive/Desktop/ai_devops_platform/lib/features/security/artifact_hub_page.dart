import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'dart:html' as html;

class ArtifactHubPage extends StatefulWidget {
  const ArtifactHubPage({super.key});

  @override
  State<ArtifactHubPage> createState() => _ArtifactHubPageState();
}

class _ArtifactHubPageState extends State<ArtifactHubPage> {
  List<dynamic> artifacts = [];
  bool loading = true;
  String searchQuery = "";

  @override
  void initState() {
    super.initState();
    _fetchArtifacts();
  }

  Future<void> _fetchArtifacts() async {
    setState(() => loading = true);
    try {
      final res = await http.get(Uri.parse('http://127.0.0.1:8000/artifacts'));
      if (res.statusCode == 200) {
        setState(() {
          artifacts = jsonDecode(res.body);
          loading = false;
        });
      }
    } catch (e) {
      setState(() => loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final filteredArtifacts = artifacts.where((a) =>
        a['name'].toString().toLowerCase().contains(searchQuery.toLowerCase()) ||
        a['type'].toString().toLowerCase().contains(searchQuery.toLowerCase())).toList();

    return Container(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildHeader(),
          const SizedBox(height: 24),
          _buildSearchBar(),
          const SizedBox(height: 24),
          Expanded(
            child: loading
                ? const Center(child: CircularProgressIndicator(color: Color(0xFFEF4444)))
                : filteredArtifacts.isEmpty
                    ? _buildEmptyState()
                    : ListView.builder(
                        itemCount: filteredArtifacts.length,
                        itemBuilder: (context, index) => _buildArtifactCard(filteredArtifacts[index]),
                      ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader() {
    return const Row(
      children: [
        Icon(Icons.inventory_2_outlined, color: Color(0xFFEF4444), size: 32),
        SizedBox(width: 16),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              "ARTIFACT & BINARY HUB",
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.w900,
                letterSpacing: 2.0,
                color: Colors.white,
              ),
            ),
            Text(
              "Centralized repository for build outputs, libraries, and container images.",
              style: TextStyle(color: Colors.white38, fontSize: 12),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildSearchBar() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.05),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white10),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: TextField(
        onChanged: (val) => setState(() => searchQuery = val),
        style: const TextStyle(color: Colors.white),
        decoration: const InputDecoration(
          hintText: "Search by binary name or type...",
          hintStyle: TextStyle(color: Colors.white24, fontSize: 14),
          border: InputBorder.none,
          icon: Icon(Icons.search, color: Colors.white24, size: 20),
        ),
      ),
    );
  }

  Widget _buildArtifactCard(dynamic artifact) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.03),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white10),
      ),
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          leading: _getTypeIcon(artifact['type']),
          title: Text(
            artifact['name'],
            style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.white, fontSize: 14),
          ),
          subtitle: Text(
            "${artifact['type']} • ${artifact['size']} • v${artifact['version']}",
            style: const TextStyle(color: Colors.white38, fontSize: 10),
          ),
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: Column(
                children: [
                  const Divider(color: Colors.white10),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      _buildDetailItem("MODIFIED", artifact['modified']),
                      _buildDetailItem("CHECKSUM", artifact['checksum']),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: () => _downloadArtifact(artifact['name']),
                          icon: const Icon(Icons.download, size: 16),
                          label: const Text("DOWNLOAD"),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.white.withOpacity(0.1),
                            foregroundColor: Colors.white,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: () => _scanArtifact(artifact['name']),
                          icon: const Icon(Icons.security, size: 16),
                          label: const Text("VULN SCAN"),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.cyanAccent.withOpacity(0.1),
                            foregroundColor: Colors.cyanAccent,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _downloadArtifact(String name) {
    final url = 'http://127.0.0.1:8000/artifacts/download/$name';
    try {
      html.window.open(url, '_blank');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Download started for $name")),
      );
    } catch (e) {
      print("Download error: $e");
    }
  }

  Future<void> _scanArtifact(String name) async {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text("Initiating deep vulnerability scan...")),
    );
    
    try {
      final res = await http.get(Uri.parse('http://127.0.0.1:8000/artifacts/scan/$name'));
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        _showScanResult(name, data);
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Scan failed: $e"), backgroundColor: Colors.red),
      );
    }
  }

  void _showScanResult(String name, dynamic data) {
    String status = data['status'];
    Color color = status == "clean" ? Colors.green : Colors.red;
    IconData icon = status == "clean" ? Icons.check_circle : Icons.warning;

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF1E1E1E),
        title: Row(
          children: [
            Icon(icon, color: color),
            const SizedBox(width: 8),
            Text("Scan Report: $name", style: const TextStyle(color: Colors.white, fontSize: 16)),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              status == "clean" 
                  ? "No known vulnerabilities identified." 
                  : "Critical threats detected in this artifact.",
              style: TextStyle(color: Colors.white70),
            ),
            if (status != "clean") ...[
              const SizedBox(height: 16),
              ...((data['findings'] as List).map((f) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  children: [
                    const Icon(Icons.bug_report, color: Colors.orangeAccent, size: 14),
                    const SizedBox(width: 8),
                    Expanded(child: Text("${f['issue']} - ${f['suggestion']}", style: const TextStyle(color: Colors.white54, fontSize: 11))),
                  ],
                ),
              ))),
            ]
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("CLOSE", style: TextStyle(color: Colors.cyanAccent)),
          ),
        ],
      ),
    );
  }

  Widget _buildDetailItem(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontSize: 8, color: Colors.white24, fontWeight: FontWeight.bold)),
        const SizedBox(height: 4),
        Text(value, style: const TextStyle(fontSize: 10, color: Colors.white70, fontFamily: 'monospace')),
      ],
    );
  }

  Widget _getTypeIcon(String type) {
    IconData icon;
    Color color;
    switch (type) {
      case "Executable":
        icon = Icons.terminal;
        color = Colors.greenAccent;
        break;
      case "Archive":
        icon = Icons.folder_zip;
        color = Colors.amberAccent;
        break;
      case "Java Binary":
        icon = Icons.coffee;
        color = Colors.orangeAccent;
        break;
      default:
        icon = Icons.description;
        color = Colors.blueAccent;
    }
    return Icon(icon, color: color, size: 24);
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.inventory_2_outlined, size: 64, color: Colors.white.withOpacity(0.1)),
          const SizedBox(height: 16),
          const Text("No artifacts found matching your search.", style: TextStyle(color: Colors.white24)),
        ],
      ),
    );
  }
}
