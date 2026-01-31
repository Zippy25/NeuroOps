import 'package:flutter/material.dart';
import '../../core/glass_container.dart';

class AboutUsPage extends StatelessWidget {
  const AboutUsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(40),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildHeader(),
          const SizedBox(height: 40),
          
          _buildInfoSection(
            "PROJECT MOTIVE & NEED",
            Icons.lightbulb_outline,
            "The complexity of modern cloud-native infrastructures (Kubernetes, Microservices) has outpaced existing management tools. "
            "DevOps engineers struggle with fragmented dashboards, opaque pipelines, and manual debugging.\n\n"
            "We built **NeuroOps** to bridge this gap. We needed a system that doesn't just display data but *understands* it. "
            "The need for an autonomous, self-healing, and intelligent DevOps platform drove the creation of this project."
          ),
          
          const SizedBox(height: 24),
          _buildInfoSection(
            "WHAT MAKES IT UNIQUE?",
            Icons.stars_rounded,
            "Unlike traditional CI/CD tools (Jenkins, GitLab CI), NeuroOps relies on **Active Intelligence**:\n\n"
            "• **Autonomous Agent (Ignis)**: Capable of triggering builds and fixing errors via natural language.\n"
            "• **Neural Visualization**: A biological 3D representation of pipeline health.\n"
            "• **Glassmorphic UI**: A premium, futuristic interface designed for clarity and speed.\n"
            "• **Polyglot Workspace**: Integrated coding environment for Python, Node.js, and Shell."
          ),

          const SizedBox(height: 24),
          _buildInfoSection(
            "UTILITY & ACCOMPLISHMENTS",
            Icons.build_circle_outlined,
            "NeuroOps streamlines the entire software delivery lifecycle. It empowers teams to:\n"
            "• Deploy faster with predictive error analysis.\n"
            "• Reduce downtime via automated chaos testing and self-healing.\n"
            "• Audit security vulnerabilities instantly across millions of lines of code."
          ),

          const SizedBox(height: 40),
          _buildSectionHeader("THE DEVELOPMENT TEAM", Icons.groups),
          const SizedBox(height: 16),
          GlassContainer(
            padding: const EdgeInsets.all(32),
            child: Column(
              children: [
                _buildTeamMember("Sivasanthosh V", "Main Developer", "Lead Architect & AI Engineer", isLead: true),
                const Divider(color: Colors.white12, height: 40),
                _buildTeamMember("Sugan M", "Other Developer", "Backend & API Integration"),
                _buildTeamMember("Saravanavel S", "Other Developer", "Frontend & UI/UX Design"),
                _buildTeamMember("Shree Dharashini S", "Other Developer", "Quality Assurance & Testing"),
                const Divider(color: Colors.white12, height: 40),
                _buildTeamMember("Ms. Ramani P", "Under Guide", "Project Mentor & Technical Advisor", isLead: true),
                const Divider(color: Colors.white12, height: 40),
                _buildTeamMember("Ms. Aishwaryadevi", "Technical Mentor", "Technical Guidance & Research Advisor", isLead: true),
              ],
            ),
          ),
          
          const SizedBox(height: 40),
          Center(
             child: Column(
               children: [
                 const Text("CONTACT US", style: TextStyle(color: Colors.white54, letterSpacing: 1.5, fontSize: 12)),
                 const SizedBox(height: 8),
                 SelectableText(
                   "sivasanthoshv@gmail.com",
                   style: TextStyle(color: Colors.cyanAccent.withOpacity(0.8), fontSize: 16, fontWeight: FontWeight.bold),
                 ),
               ],
             ),
          ),
          const SizedBox(height: 80),
        ],
      ),
    );
  }

  Widget _buildHeader() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          "ABOUT NEUROOPS",
          style: TextStyle(
            fontSize: 32,
            fontWeight: FontWeight.w900,
            letterSpacing: 2.0,
            color: Colors.white,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          "Intelligence at Scale.",
          style: TextStyle(
            color: Colors.cyanAccent.withOpacity(0.8),
            fontSize: 14,
            letterSpacing: 1.5,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }

  Widget _buildSectionHeader(String title, IconData icon) {
    return Row(
      children: [
        Icon(icon, color: const Color(0xFFEF4444), size: 20),
        const SizedBox(width: 12),
        Text(
          title,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.bold,
            color: Color(0xFFEF4444),
            letterSpacing: 1.5,
          ),
        ),
      ],
    );
  }

  Widget _buildInfoSection(String title, IconData icon, String content) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionHeader(title, icon),
        const SizedBox(height: 12),
        GlassContainer(
          padding: const EdgeInsets.all(24),
          child: Text(
            content,
            style: const TextStyle(height: 1.6, color: Colors.white70, fontSize: 14),
          ),
        ),
      ],
    );
  }

  Widget _buildTeamMember(String name, String role, String desc, {bool isLead = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: isLead ? const Color(0xFFEF4444).withOpacity(0.2) : Colors.white.withOpacity(0.05),
              shape: BoxShape.circle,
              border: isLead ? Border.all(color: const Color(0xFFEF4444).withOpacity(0.5)) : null,
            ),
            child: Text(
              name.substring(0, 1),
              style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white, fontSize: isLead ? 20 : 16),
            ),
          ),
          const SizedBox(width: 20),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(name, style: TextStyle(fontSize: isLead ? 18 : 16, fontWeight: FontWeight.bold, color: Colors.white)),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Text(role, style: TextStyle(fontSize: 13, color: isLead ? const Color(0xFFEF4444) : Colors.cyanAccent)),
                    const SizedBox(width: 8),
                    Container(width: 4, height: 4, decoration: const BoxDecoration(color: Colors.white24, shape: BoxShape.circle)),
                    const SizedBox(width: 8),
                    Text(desc, style: TextStyle(fontSize: 12, color: Colors.white.withOpacity(0.5))),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
