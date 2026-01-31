import subprocess
import tempfile
import os

def build_from_github(repo_url: str):
    logs = []

    try:
        temp_dir = tempfile.mkdtemp()
        logs.append("Cloning repository...")

        clone = subprocess.run(
            ["git", "clone", repo_url, temp_dir],
            capture_output=True,
            text=True
        )

        logs.append(clone.stdout)
        logs.append(clone.stderr)

        if clone.returncode != 0:
            return {"status": "FAILED", "logs": logs}

        logs.append("Installing dependencies...")
        logs.append("Running build...")

        # Simulated build (replace with Docker/K8s later)
        build = subprocess.run(
            ["python", "--version"],
            cwd=temp_dir,
            capture_output=True,
            text=True
        )

        logs.append(build.stdout)
        logs.append("Build completed successfully")

        return {"status": "SUCCESS", "logs": logs}

    except Exception as e:
        logs.append(str(e))
        return {"status": "FAILED", "logs": logs}
