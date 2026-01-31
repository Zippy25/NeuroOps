import time
from email_service import send_build_notification

def run_pipeline():
    stages = [
        ("Checkout Code", 2),
        ("Install Dependencies", 3),
        ("Run Tests", 4),
        ("Build Artifact", 3),
        ("Deploy", 2),
    ]

    logs = []
    for stage, delay in stages:
        logs.append(f"[START] {stage}")
        time.sleep(delay)
        logs.append(f"[SUCCESS] {stage}")

    # Send email notification after successful pipeline
    recipient_email = "recipient@example.com"  # Replace with actual recipient email
    repository_url = "https://github.com/your-repo"  # Replace with actual repo URL
    build_status = "COMPLETED"

    send_build_notification(recipient_email, repository_url, build_status, logs)

    return logs
