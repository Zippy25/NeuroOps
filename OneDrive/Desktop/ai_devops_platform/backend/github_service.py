import subprocess
import os


def clone_repo(repo_url: str, branch: str = "main"):
    repo_url = repo_url.strip().rstrip("/")
    
    # Support for GitHub slugs (e.g., 'user/repo')
    if not repo_url.startswith("http") and not repo_url.startswith("git@"):
        repo_url = f"https://github.com/{repo_url}"
    
    base_dir = "repos"
    os.makedirs(base_dir, exist_ok=True)

    repo_name = repo_url.split("/")[-1].replace(".git", "")
    repo_path = os.path.abspath(os.path.join(base_dir, repo_name))

    # Clean up if exists to ensure fresh sync
    if os.path.exists(repo_path):
        import shutil
        import stat
        import time

        def on_rm_error(func, path, exc_info):
            # Try to change permissions and retry
            try:
                os.chmod(path, stat.S_IWRITE)
                func(path)
            except:
                pass

        # Strategy 1: shutil.rmtree with onerror
        shutil.rmtree(repo_path, onerror=on_rm_error)
        
        # Strategy 2: If still exists, try Windows-specific command
        if os.path.exists(repo_path):
            try:
                subprocess.run(["cmd", "/c", "rd", "/s", "/q", repo_path], check=True)
            except:
                pass
        
        # Give OS a moment to release file handles
        if os.path.exists(repo_path):
            time.sleep(0.5)

    try:
        # Try cloning with specified branch
        subprocess.run(
            ["git", "clone", "--depth", "1", "-b", branch, repo_url, repo_path],
            check=True,
            capture_output=True,
            text=True
        )
        return repo_path
    except subprocess.CalledProcessError:
        # Fallback: clone without branch specification (pulls default)
        try:
            subprocess.run(
                ["git", "clone", "--depth", "1", repo_url, repo_path],
                check=True,
                capture_output=True,
                text=True
            )
            return repo_path
        except subprocess.CalledProcessError as e:
            print(f"Clone error: {e.stderr}")
            raise Exception(f"Failed to clone repository: {e.stderr}")

def get_main_content(repo_path: str):
    """
    Attempts to find and read the main file of the project.
    """
    priority_files = ["main.py", "index.js", "App.js", "README.md", "main.dart"]
    
    for filename in priority_files:
        # Search recursively for these files
        for root, dirs, files in os.walk(repo_path):
            if filename in files:
                file_path = os.path.join(root, filename)
                with open(file_path, "r", encoding="utf-8") as f:
                    return f.read(), filename
    
    # Fallback: return the first file found if none of the priority ones exist
    for root, dirs, files in os.walk(repo_path):
        for f in files:
            if not f.startswith("."):
                file_path = os.path.join(root, f)
                with open(file_path, "r", encoding="utf-8") as file:
                    return file.read(), f
                    
    return "# No readable files found", "empty"
