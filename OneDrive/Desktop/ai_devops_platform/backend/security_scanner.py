import os

def run_security_scan(project_path: str):
    """
    Performs a REAL scan of the local project directory for sensitive tokens.
    """
    from datetime import datetime
    findings = []
    logs = []
    # Sensitive patterns to look for
    keywords = ["API_KEY", "SECRET", "PASSWORD", "PRIVATE_KEY", "TOKEN"]
    
    timestamp = datetime.now().strftime("%Y-%m-%d %H:%M:%S")
    logs.append(f"[{timestamp}] 🔍 Starting System-Wide Security Audit at {project_path}")
    logs.append(f"[{timestamp}] 📁 Identifying sensitive signatures: {', '.join(keywords)}")
    
    # Files to ignore
    ignore_dirs = [".git", "node_modules", ".venv", "build", "__pycache__", ".dart_tool"]
    
    try:
        scanned_count = 0
        total_files = sum([len([f for f in files if f.endswith((".py", ".dart", ".js", ".env", ".json", ".md"))]) 
                          for _, _, files in os.walk(project_path)])
        
        for root, dirs, files in os.walk(project_path):
            dirs[:] = [d for d in dirs if d not in ignore_dirs]
            
            for file in files:
                if file.endswith((".py", ".dart", ".js", ".env", ".json", ".md")):
                    file_path = os.path.join(root, file)
                    rel_path = os.path.relpath(file_path, project_path)
                    scanned_count += 1
                    
                    # Progress indicator every 10 files
                    if scanned_count % 10 == 0:
                        progress = int((scanned_count / max(total_files, 1)) * 100)
                        timestamp = datetime.now().strftime("%H:%M:%S")
                        logs.append(f"[{timestamp}] 📊 Progress: {progress}% ({scanned_count}/{total_files} files)")
                    
                    if scanned_count % 5 == 0:
                        timestamp = datetime.now().strftime("%H:%M:%S")
                        logs.append(f"[{timestamp}] 📄 Analyzing {rel_path}...")
                        
                    try:
                        with open(file_path, "r", encoding="utf-8") as f:
                            content = f.read()
                            lines = content.splitlines()
                            for i, line in enumerate(lines):
                                for kw in keywords:
                                    if kw in line.upper():
                                        timestamp = datetime.now().strftime("%H:%M:%S")
                                        severity = "CRITICAL" if ".env" in file or kw == "PRIVATE_KEY" else "HIGH"
                                        logs.append(f"[{timestamp}] ⚠️  [{severity}] Vulnerability FOUND in {rel_path} L{i+1}")
                                        suggestion = ""
                                        if kw == "API_KEY":
                                            suggestion = "Rotate the API Key immediately and use a Secret Manager or environment variables instead of hardcoding."
                                        elif kw == "SECRET":
                                            suggestion = "Remove the hardcoded secret and use a secure configuration service or vaulted environment variables."
                                        elif kw == "PASSWORD":
                                            suggestion = "Never commit passwords to source control. Use your platform's secret storage or managed identity."
                                        elif kw == "PRIVATE_KEY":
                                            suggestion = "CRITICAL: Private keys must NEVER be in source code. Revoke this key immediately and use an HSM or Cloud KMS."
                                        elif kw == "TOKEN":
                                            suggestion = "Hardcoded tokens are a major risk. Use OAuth or short-lived credentials managed via environment secrets."

                                        findings.append({
                                            "file": rel_path,
                                            "issue": f"Potential sensitive token found: {kw}",
                                            "severity": severity,
                                            "line": i + 1,
                                            "suggestion": suggestion
                                        })
                    except:
                        continue
        
        timestamp = datetime.now().strftime("%Y-%m-%d %H:%M:%S")
        logs.append(f"[{timestamp}] ✅ Audit complete. Scanned {scanned_count} files.")
        if findings:
            logs.append(f"[{timestamp}] 🚨 Found {len(findings)} potential security risks.")
        else:
            logs.append(f"[{timestamp}] ✓ No security vulnerabilities detected.")
    except Exception as e:
        timestamp = datetime.now().strftime("%Y-%m-%d %H:%M:%S")
        logs.append(f"[{timestamp}] ❌ Error: {str(e)}")
        return {"status": "error", "message": str(e), "logs": logs}

    return {
        "status": "completed",
        "total_files_scanned": scanned_count,
        "findings": findings[:15],
        "logs": logs,
        "summary": f"Scan completed. Analyzed {scanned_count} source files and found {len(findings)} potential security risks."
    }

def scan_single_file(file_path: str):
    """
    Scans a single file for sensitive tokens.
    """
    findings = []
    keywords = ["API_KEY", "SECRET", "PASSWORD", "PRIVATE_KEY", "TOKEN"]
    
    try:
        if not os.path.exists(file_path):
            return {"status": "error", "message": "File not found"}
            
        with open(file_path, "r", encoding="utf-8") as f:
            content = f.read()
            lines = content.splitlines()
            for i, line in enumerate(lines):
                for kw in keywords:
                    if kw in line.upper():
                        suggestion = ""
                        if kw == "API_KEY":
                            suggestion = "Rotate the API Key immediately and use a Secret Manager."
                        elif kw == "SECRET":
                            suggestion = "Remove the hardcoded secret and use vaulted variables."
                        elif kw == "PASSWORD":
                            suggestion = "Never commit passwords to source control."
                        elif kw == "PRIVATE_KEY":
                            suggestion = "Revoke this key immediately and use an HSM."
                        elif kw == "TOKEN":
                            suggestion = "Use OAuth or short-lived credentials."

                        findings.append({
                            "issue": f"{kw} Detected",
                            "severity": "CRITICAL" if kw == "PRIVATE_KEY" else "HIGH",
                            "line": i + 1,
                            "suggestion": suggestion
                        })
                        
        if findings:
            return {"status": "vulnerable", "findings": findings}
        return {"status": "clean", "message": "No threats detected in this artifact."}
        
    except Exception as e:
        return {"status": "error", "message": str(e)}
