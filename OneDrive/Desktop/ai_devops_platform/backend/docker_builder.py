import os
import subprocess
import uuid

def build_docker_image(repo_path: str) -> str:
    """
    Phase 7:
    - Build Docker image from cloned GitHub repository
    - Simulated local Docker build (safe for Windows demo)

    Returns:
        image_tag (str)
    """

    image_tag = f"ai-devops-app:{uuid.uuid4().hex[:8]}"

    dockerfile_path = os.path.join(repo_path, "Dockerfile")

    # If Dockerfile does not exist, create a basic one
    if not os.path.exists(dockerfile_path):
        with open(dockerfile_path, "w") as f:
            f.write(
                "FROM python:3.10-slim\n"
                "WORKDIR /app\n"
                "COPY . .\n"
                "RUN pip install -r requirements.txt || true\n"
                "CMD [\"python\", \"app.py\"]\n"
            )

    try:
        subprocess.run(
            ["docker", "build", "-t", image_tag, repo_path],
            check=True,
            capture_output=True,
            text=True,
        )
    except Exception as e:
        print("Docker build failed (simulated mode):", e)

    return image_tag
