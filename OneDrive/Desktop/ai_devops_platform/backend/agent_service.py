import os
import re
from typing import Dict, Any
from pipeline_manager import execute_pipeline, PIPELINE_STATE, get_saved_repos
from github_service import clone_repo
from metrics_store import get_metrics_data

# Feature Knowledge Base for the AI DevOps Platform
FEATURE_KNOWLEDGE = {
    "dashboard": "The Mission Control Dashboard provides a real-time view of your entire DevOps ecosystem. It shows CPU/Memory usage, network I/O, cloud region status, and a live deployment stream. The Neural Trend Analysis chart displays a 7-day rolling average of build success rates.",
    "workspace": "The Collaborative Workspace is a polyglot code editor supporting Python, JavaScript (Node.js), and Shell scripts. You can execute code directly in the browser, sync GitHub repositories, and work on multiple files simultaneously using the tab system.",
    "pipelines": "The Neural Pipeline Orchestrator is the heart of your CI/CD automation. It uses a DAG (Directed Acyclic Graph) visualization with glowing nodes representing Docker containers for each build stage. Real-time logs stream directly from the runner.",
    "monitoring": "The Cloud Health Heatmap provides a GitHub-style visualization of your microservices' health across multiple regions. Red blocks indicate critical failures, amber shows warnings, and green means healthy.",
    "security": "The AI Security Scanner proactively detects vulnerabilities like Log4j exploits, exposed secrets in code, and misconfigurations. It categorizes findings by severity (Critical, High, Medium, Low) and provides remediation suggestions.",
    "audit": "The Immutable Audit Trail logs every action in the system—who deployed what, when, and the outcome. This is essential for SOC2 and ISO compliance. Events stream in real-time.",
    "agent": "Ignis is the autonomous AI agent that powers this platform. It can trigger pipelines, sync repositories, analyze system health, navigate the UI, and answer questions about any feature. It understands natural language commands.",
    "neural_nodes": "Each hexagonal node in the pipeline graph represents an isolated Docker container executing a build step (e.g., Install, Lint, Test, Build, Deploy). The gradient connectors show data flow between stages.",
    "email_alerts": "The platform sends email notifications for both pipeline success and failure. The SMTP configuration in the backend uses Mailtrap by default, but you can configure any SMTP server.",
    "polyglot": "Polyglot execution means you can run Python, JavaScript (Node.js), or Shell scripts directly in the workspace editor. Just select the language from the dropdown and click Run.",
    "git_sync": "The Git Sync feature allows you to clone any public GitHub repository directly into the workspace. Just paste the URL or use a short slug like 'flutter/flutter'.",
    "metrics": "Real-time metrics include CPU usage, memory footprint, network I/O, active pipeline count, total projects, and a reliability score based on historical build data.",
    "glassmorphism": "The UI uses a glassmorphism design system—frosted glass containers with blur effects, subtle borders, and glowing accents. This creates a premium, futuristic aesthetic."
}

class IgnisAgent:
    """
    Ignis: The autonomous DevOps Agent.
    Can trigger pipelines, sync repos, analyze system health, and answer any question.
    """
    
    def __init__(self):
        self.name = "Ignis"
        self.context = {}

    def get_feature_knowledge(self, query: str) -> str:
        """Search the knowledge base for relevant information."""
        query_lower = query.lower()
        for key, value in FEATURE_KNOWLEDGE.items():
            if key in query_lower:
                return value
        
        # Fuzzy matching for partial terms
        keywords = {
            "heat": "monitoring", "map": "monitoring", "grid": "monitoring",
            "scan": "security", "vulnerab": "security", "threat": "security",
            "log": "audit", "trail": "audit", "compliance": "audit",
            "editor": "workspace", "code": "workspace", "script": "polyglot",
            "build": "pipelines", "ci": "pipelines", "cd": "pipelines", "deploy": "pipelines",
            "email": "email_alerts", "notification": "email_alerts",
            "glass": "glassmorphism", "ui": "glassmorphism", "design": "glassmorphism",
            "node": "neural_nodes", "hexagon": "neural_nodes", "graph": "neural_nodes",
            "who are you": "agent", "what can you": "agent", "ignis": "agent"
        }
        
        for kw, feature_key in keywords.items():
            if kw in query_lower:
                return FEATURE_KNOWLEDGE.get(feature_key, "")
        
        return ""

    def process_command(self, query: str, background_tasks=None) -> Dict[str, Any]:
        query_lower = query.lower()
        
        # 1. Trigger Pipeline Command
        if any(x in query_lower for x in ["build", "start pipeline", "run pipeline", "trigger"]):
            match = re.search(r"(?:for|repo|repository)\s+([https://\S]+)", query)
            repo_url = match.group(1) if match else None
            
            if not repo_url:
                slug_match = re.search(r"([\w\-]+/[\w\-]+)", query)
                if slug_match:
                    repo_url = f"https://github.com/{slug_match.group(1)}"

            if repo_url:
                if background_tasks:
                    from fastapi import BackgroundTasks
                    background_tasks.add_task(execute_pipeline, repo_url)
                    return {
                        "reply": f"🔥 Understood. I am igniting the pipeline for **{repo_url}**. You can track the progress in the Pipelines tab.",
                        "action": "TRIGGER_PIPELINE",
                        "data": {"repo_url": repo_url}
                    }
                return {"reply": "I'm ready to build, but I need a background executor context to start it safely.", "action": "ERROR"}
            
            return {"reply": "I'd love to start a build, but I couldn't find a repository URL in your message. Try 'Build https://github.com/user/repo'.", "action": "PROMPT_URL"}

        # 2. Metrics & Health Command
        if any(x in query_lower for x in ["health", "status", "metrics", "how are we"]):
            metrics = get_metrics_data(get_saved_repos(), PIPELINE_STATE)
            return {
                "reply": f"📊 System Status Report:\n\n• **Projects Synced**: {metrics['total_projects']}\n• **Active Pipelines**: {metrics['active_pipelines']}\n• **Success Rate**: {metrics['success_rate']}%\n• **CPU Load**: {metrics['cpu_used']}\n• **Memory**: {metrics['memory_used']}\n\nAll systems nominal. Ready for combat.",
                "action": "SHOW_METRICS",
                "data": metrics
            }

        # 3. Sync Repository Command
        if any(x in query_lower for x in ["sync", "clone", "pull"]):
            match = re.search(r"(?:repo|repository)\s+([https://\S]+)", query)
            repo_url = match.group(1) if match else None
            if not repo_url:
                slug_match = re.search(r"([\w\-]+/[\w\-]+)", query)
                if slug_match:
                    repo_url = f"https://github.com/{slug_match.group(1)}"
            
            if repo_url:
                try:
                    path = clone_repo(repo_url)
                    return {
                        "reply": f"📥 Successfully synchronized **{repo_url}** into the local workspace. Files are ready for analysis.",
                        "action": "SYNC_REPO",
                        "data": {"path": path}
                    }
                except Exception as e:
                    return {"reply": f"❌ Failed to sync: {str(e)}", "action": "ERROR"}

        # 4. UI Navigation Command - CRITICAL: Must work
        navigation_triggers = ["open", "go to", "navigate", "switch to", "show me", "take me", "view", "let's see", "jump to"]
        # Avoid treating code/snippet requests as navigation
        code_indicators = ["code", "snippet", "example", "python", "java", "c", "c++", "cpp"]
        if any(x in query_lower for x in navigation_triggers) and not any(k in query_lower for k in code_indicators):
            target = "dashboard"
            if any(x in query_lower for x in ["code", "editor", "work", "script", "polyglot"]):
                target = "workspace"
            elif any(x in query_lower for x in ["pipe", "flow", "build", "process", "ci/cd", "ci cd"]):
                target = "pipelines"
            elif any(x in query_lower for x in ["secur", "scan", "threat", "vulnerab", "shield", "protect"]):
                target = "security"
            elif any(x in query_lower for x in ["monit", "health", "heat", "grid", "latency", "uptime"]):
                target = "monitoring"
            elif any(x in query_lower for x in ["audit", "log", "compliance", "trace", "history", "ledger"]):
                target = "audit"
            elif any(x in query_lower for x in ["about", "team", "info", "contact", "developer"]):
                target = "about"
            elif any(x in query_lower for x in ["dash", "home", "main", "control", "status"]):
                target = "dashboard"
            
            return {
                "reply": f"🚀 Request received. I'm taking you to the **{target.capitalize()}** panel.",
                "action": "NAVIGATE",
                "data": {"target": target}
            }

        # 4.b Theme Switching
        if any(x in query_lower for x in ["theme", "mode", "dark", "light", "system"]):
            mode = "system"
            if "dark" in query_lower: mode = "dark"
            elif "light" in query_lower: mode = "light"
            
            return {
                "reply": f"🎨 Switching visual interface to **{mode.upper()}** mode.",
                "action": "CHANGE_THEME",
                "data": {"mode": mode}
            }

        # 5. Help / Capabilities
        if any(x in query_lower for x in ["help", "what can you do", "capabilities"]):
            return {
                "reply": "I am **Ignis**, your autonomous DevOps sentinel. Here's what I can do:\n\n"
                         "🔥 **Trigger Pipelines**: 'Build flutter/flutter'\n"
                         "📥 **Sync Repos**: 'Clone user/repo'\n"
                         "🎨 **Theme Control**: 'Switch to Light Mode'\n"
                         "🧭 **Navigate**: 'Open code editor', 'Go to About Us'\n"
                         "💻 **Coding**: 'Show me a Python example'\n\n"
                         "I understand natural language. Just ask!",
                "action": "HELP"
            }

        # 6. Feature Knowledge Base - Intelligent Explanations
        if any(x in query_lower for x in ["what is", "explain", "how does", "tell me about", "describe", "what does"]):
            knowledge = self.get_feature_knowledge(query_lower)
            if knowledge:
                return {"reply": f"📖 **Feature Explanation**:\n\n{knowledge}", "action": "EXPLAIN"}
            else:
                return {"reply": "I don't have specific documentation for that yet. Try asking about: dashboard, pipelines, security, monitoring, audit, workspace, or agent.", "action": "EXPLAIN"}

        # 6.b Code Snippet Requests: return small example snippets for Python, Java, C, or JS when asked
        if any(k in query_lower for k in ["code", "snippet", "example", "show me", "give me"]) and re.search(r"\b(python|java|c|c\+\+|cpp|js|javascript|node)\b", query_lower):
            lang_match = re.search(r"\b(python|java|c|c\+\+|cpp|js|javascript|node)\b", query_lower)
            lang = lang_match.group(1) if lang_match else "python"
            if lang == 'python':
                code = (
                    "# Python example: Hello world and Fibonacci\n"
                    "def fib(n):\n"
                    "    a, b = 0, 1\n"
                    "    for _ in range(n):\n"
                    "        a, b = b, a + b\n"
                    "    return a\n\n"
                    "if __name__ == '__main__':\n"
                    "    print('Hello from Ignis!')\n"
                    "    print('Fib(10)=', fib(10))\n"
                )
            elif lang in ('c', 'c++', 'cpp'):
                code = (
                    "/* C example: Hello world */\n"
                    "#include <stdio.h>\n\n"
                    "int main() {\n"
                    "    printf(\"Hello from Ignis!\\n\");\n"
                    "    return 0;\n"
                    "}\n"
                )
            elif lang == 'java':
                code = (
                    "// Java example: Hello world\n"
                    "public class HelloIgnis {\n"
                    "    public static void main(String[] args) {\n"
                    "        System.out.println(\"Hello from Ignis!\");\n"
                    "    }\n"
                    "}\n"
                )
            elif lang in ('js', 'javascript', 'node'):
                code = (
                    "// JavaScript (Node.js) example: Hello world & Async\n"
                    "console.log('Hello from Ignis!');\n\n"
                    "async function fetchData() {\n"
                    "    return new Promise(resolve => setTimeout(() => resolve('Data Loaded'), 1000));\n"
                    "}\n\n"
                    "fetchData().then(console.log);"
                )
            else:
                code = "// Example code not available for requested language."

            return {"reply": f"Here is a small {lang} example.", "action": "CODE_SNIPPET", "data": {"language": lang, "code": code}}

        # 7. Who are you / Identity
        if any(x in query_lower for x in ["who are you", "your name", "introduce yourself"]):
            return {
                "reply": "🔥 I am **Ignis**, the autonomous AI powering this DevOps platform.\n\nI was designed to be your command-line companion—except I don't need a command line. I can trigger builds, analyze failures, navigate the UI, and explain any feature. I am always watching, always learning.\n\nWhat shall we ignite today?",
                "action": "IDENTITY"
            }

        # 8. Greetings
        if any(x in query_lower for x in ["hello", "hi", "hey", "good morning", "good evening"]):
            return {
                "reply": "👋 Hello, Commander! I'm Ignis, your autonomous DevOps sentinel. All systems are operational.\n\nNeed me to trigger a build? Navigate somewhere? Explain a feature? Just say the word.",
                "action": "GREET"
            }

        # 9. Fallback with suggestions
        return {
            "reply": "I'm here to help! Here are some things you can ask:\n\n• 'Open the code editor'\n• 'Build flutter/flutter'\n• 'What is the security scanner?'\n• 'Show me system health'\n• 'Go to audit logs'\n\nI understand natural language, so just ask!",
            "action": "FALLBACK"
        }

# Global Instance
agent = IgnisAgent()
