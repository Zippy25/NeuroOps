import os
import time
import hashlib

def get_artifacts(project_path: str):
    """
    Returns a list of build artifacts found in the project's artifacts directory.
    If the directory doesn't exist, it creates it for demonstration.
    """
    artifacts_dir = os.path.join(project_path, "artifacts")
    
    if not os.path.exists(artifacts_dir):
        os.makedirs(artifacts_dir)
        # Create some dummy artifacts for demonstration if none exist
        _create_dummy_artifacts(artifacts_dir)
        
    artifacts_list = []
    for root, dirs, files in os.walk(artifacts_dir):
        for file in files:
            file_path = os.path.join(root, file)
            rel_path = os.path.relpath(file_path, artifacts_dir)
            stats = os.stat(file_path)
            
            # Simple hash for checksum simulation
            hasher = hashlib.md5()
            hasher.update(file.encode())
            checksum = hasher.hexdigest()[:8].upper()
            
            artifacts_list.append({
                "name": file,
                "path": rel_path,
                "size": f"{stats.st_size / 1024:.1f} KB",
                "modified": time.strftime('%Y-%m-%d %H:%M:%S', time.localtime(stats.st_mtime)),
                "type": _get_file_type(file),
                "checksum": f"MD5:{checksum}",
                "version": "1.0." + str(int(stats.st_mtime) % 100)
            })
            
    return sorted(artifacts_list, key=lambda x: x['modified'], reverse=True)

def _get_file_type(filename: str):
    ext = os.path.splitext(filename)[1].lower()
    if ext in ['.exe', '.msi', '.app']: return "Executable"
    if ext in ['.zip', '.tar', '.gz']: return "Archive"
    if ext in ['.jar', '.war']: return "Java Binary"
    if ext in ['.js', '.py', '.dart']: return "Source Code"
    if ext in ['.json', '.yaml', '.yml']: return "Configuration"
    return "Binary"

def _create_dummy_artifacts(directory: str):
    """Helper to create dummy files for a filled UI experience."""
    dummies = [
        ("inferno-backend-v1.0.4.zip", "Build archive for backend production."),
        ("system-metrics-collector.exe", "Windows service for metrics gathering."),
        ("deployment-config.yaml", "Standard production deployment spec."),
        ("api-gateway-v2.1.jar", "Java compiled API gateway binary."),
    ]
    for name, content in dummies:
        with open(os.path.join(directory, name), "w") as f:
            f.write(content)
