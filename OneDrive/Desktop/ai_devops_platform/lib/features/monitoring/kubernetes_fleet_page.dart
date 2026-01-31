import 'package:flutter/material.dart';
import '../../core/glass_container.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';

class KubernetesFleetPage extends StatefulWidget {
  const KubernetesFleetPage({super.key});

  @override
  State<KubernetesFleetPage> createState() => _KubernetesFleetPageState();
}

class _KubernetesFleetPageState extends State<KubernetesFleetPage> {
  Map k8sData = {};
  bool loading = true;

  @override
  void initState() {
    super.initState();
    fetchK8s();
  }

  void fetchK8s() async {
    try {
      final res = await http.get(
        Uri.parse('http://127.0.0.1:8000/infrastructure/k8s'),
      );
      if (res.statusCode == 200 && mounted) {
        setState(() {
          k8sData = jsonDecode(res.body);
          loading = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            "KUBERNETES FLEET MANAGER",
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w900,
              color: Color(0xFFEF4444),
              letterSpacing: 1.5,
            ),
          ),
          const Text(
            "REAL-TIME ORCHESTRATION CONSOLE",
            style: TextStyle(
              fontSize: 10,
              color: Colors.white24,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 32),
          loading
              ? const Center(
                  child: CircularProgressIndicator(color: Color(0xFFEF4444)),
                )
              : _buildK8sStatus(),
        ],
      ),
    );
  }

  Widget _buildK8sStatus() {
    bool active = k8sData['status'] == "ACTIVE";
    return Expanded(
      child: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        child: Column(
          children: [
            GlassContainer(
              padding: const EdgeInsets.all(32),
              child: Column(
                children: [
                  Icon(
                    active ? Icons.settings_input_component : Icons.cloud_off,
                    size: 64,
                    color: active ? Colors.cyanAccent : Colors.redAccent,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    active ? "K8S CONTEXT DETECTED" : "K8S SYSTEM INACTIVE",
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    k8sData['context'] ?? "No deployment metadata found.",
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Colors.white70, fontSize: 13),
                  ),
                  if (!active && k8sData['provider'] != null) ...[
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.orangeAccent.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: Colors.orangeAccent.withOpacity(0.3)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Icon(Icons.info_outline, color: Colors.orangeAccent, size: 16),
                              const SizedBox(width: 8),
                              Text(
                                "STATUS: ${k8sData['provider']}",
                                style: const TextStyle(
                                  color: Colors.orangeAccent,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Text(
                            _getSetupInstructions(k8sData['provider']),
                            style: const TextStyle(color: Colors.white60, fontSize: 11, height: 1.4),
                          ),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: 24),
                  if (!active)
                    ElevatedButton.icon(
                      onPressed: () => fetchK8s(),
                      icon: const Icon(Icons.refresh),
                      label: const Text("RETRY CONNECTION"),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFFEF4444).withOpacity(0.2),
                        foregroundColor: const Color(0xFFEF4444),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 32),
            _buildFleetMetrics(),
            if (active) ...[
              const SizedBox(height: 32),
              _buildDetailedSection(
                title: "CLUSTER NODES",
                subtitle: "The physical or virtual machines in your fleet.",
                icon: Icons.dns_outlined,
                items: (k8sData['nodes_list'] as List? ?? []).map((n) => _buildNodeItem(n)).toList(),
                explanation: "Nodes are the 'Worker Bees' of your cluster. They provide the actual CPU and Memory resources where your containers run. In a production environment, you would have multiple nodes for high availability.",
              ),
              const SizedBox(height: 32),
              _buildDetailedSection(
                title: "ACTIVE PODS",
                subtitle: "The smallest deployable units containing your apps.",
                icon: Icons.extension_outlined,
                items: (k8sData['pods_list'] as List? ?? []).map((p) => _buildPodItem(p)).toList(),
                explanation: "Pods are like 'Suitcases' for your containers. A Pod can hold one or more containers that need to work together. Kubernetes manages these pods—starting, stopping, and scaling them automatically across your nodes.",
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildDetailedSection({
    required String title,
    required String subtitle,
    required IconData icon,
    required List<Widget> items,
    required String explanation,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, color: const Color(0xFFEF4444), size: 20),
            const SizedBox(width: 12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1.2,
                  ),
                ),
                Text(
                  subtitle,
                  style: const TextStyle(fontSize: 9, color: Colors.white24),
                ),
              ],
            ),
          ],
        ),
        const SizedBox(height: 16),
        GlassContainer(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                explanation,
                style: TextStyle(
                  fontSize: 11,
                  color: Colors.white.withOpacity(0.5),
                  fontStyle: FontStyle.italic,
                ),
              ),
              const SizedBox(height: 16),
              const Divider(color: Colors.white10),
              const SizedBox(height: 8),
              if (items.isEmpty)
                const Center(
                  child: Padding(
                    padding: EdgeInsets.all(24.0),
                    child: Text("No items detected", style: TextStyle(color: Colors.white24)),
                  ),
                )
              else
                ...items,
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildNodeItem(Map node) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(
              color: node['status'] == 'Ready' ? Colors.greenAccent : Colors.redAccent,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(node['name'], style: const TextStyle(fontWeight: FontWeight.bold)),
                Text("${node['os']} | ${node['version']}", style: const TextStyle(fontSize: 9, color: Colors.white24)),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.05),
              borderRadius: BorderRadius.circular(4),
            ),
            child: Text(
              node['status'].toUpperCase(),
              style: TextStyle(
                color: node['status'] == 'Ready' ? Colors.greenAccent : Colors.redAccent,
                fontSize: 8,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPodItem(Map pod) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Icon(
            Icons.layers_outlined,
            size: 14,
            color: pod['status'] == 'Running' ? Colors.cyanAccent : Colors.orangeAccent,
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(pod['name'], style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                Text("${pod['namespace']} | IP: ${pod['ip'] ?? 'N/A'}", style: const TextStyle(fontSize: 9, color: Colors.white24)),
              ],
            ),
          ),
          Text(
            pod['status'],
            style: TextStyle(
              color: pod['status'] == 'Running' ? Colors.cyanAccent : Colors.orangeAccent,
              fontSize: 9,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFleetMetrics() {
    return Row(
      children: [
        Expanded(
          child: _metricCard(
            "NODES",
            k8sData['nodes'] ?? "0/0",
            Icons.dns_outlined,
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: _metricCard(
            "PODS",
            k8sData['pods'] ?? "0",
            Icons.extension_outlined,
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: _metricCard(
            "CONTEXT",
            k8sData['provider'] ?? "Unknown",
            Icons.hub_outlined,
          ),
        ),
      ],
    );
  }

  Widget _metricCard(String label, String value, IconData icon) {
    return GlassContainer(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 16, color: Colors.white24),
          const SizedBox(height: 8),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          Text(
            label,
            style: const TextStyle(fontSize: 9, color: Colors.white24),
          ),
        ],
      ),
    );
  }

  String _getSetupInstructions(String? provider) {
    switch (provider) {
      case 'Not Installed':
        return 'kubectl is not installed. Install it from kubernetes.io/docs/tasks/tools/ to enable Kubernetes monitoring.';
      case 'Not Configured':
        return 'No Kubernetes cluster is configured. Run "kubectl config set-context" to connect to a cluster.';
      case 'Timeout':
        return 'Connection timed out. Check if your cluster is running and accessible.';
      case 'Offline':
        return 'Cluster is offline or unreachable. Verify your cluster is running and network connectivity is available.';
      default:
        return 'Kubernetes monitoring is currently unavailable. Check your kubectl configuration.';
    }
  }
}
