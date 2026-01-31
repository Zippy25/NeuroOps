import smtplib
import os
from email.mime.text import MIMEText
from email.mime.multipart import MIMEMultipart
import logging

# Configuration via environment variables (Recommended for security)
# Note: For Gmail, you MUST use an "App Password" if 2FA is enabled.
SMTP_SERVER = os.getenv("SMTP_SERVER", "smtp.gmail.com")
SMTP_PORT = int(os.getenv("SMTP_PORT", "587"))
SMTP_USER = os.getenv("SMTP_USER", "sivasanthoshv@gmail.com")
SMTP_PASS = os.getenv("SMTP_PASS", "sasb aauo jaxj jfqf") # Updated with App Password

# Configure logging for debugging
logging.basicConfig(level=logging.INFO, format='%(asctime)s - %(levelname)s - %(message)s')

def send_email(to_email, subject, body_html):
    """Core email sending logic."""
    if not to_email:
        logging.error("❌ No recipient email provided.")
        return False, "No recipient email provided."

    if not SMTP_USER or not SMTP_PASS:
        logging.warning("⚠️ SMTP credentials not configured.")
        return False, "SMTP credentials not configured."

    msg = MIMEMultipart()
    msg['From'] = SMTP_USER
    msg['To'] = to_email
    msg['Subject'] = subject
    msg.attach(MIMEText(body_html, 'html'))

    try:
        logging.info(f"Connecting to {SMTP_SERVER}:{SMTP_PORT}...")
        with smtplib.SMTP(SMTP_SERVER, SMTP_PORT, timeout=10) as server:
            server.set_debuglevel(1) # Enable verbose output for debugging
            server.starttls()
            logging.info(f"Authenticating as {SMTP_USER}...")
            server.login(SMTP_USER, SMTP_PASS)
            logging.info("Sending email...")
            server.send_message(msg)
        logging.info(f"✅ Success: Email sent to {to_email}")
        return True, "Email sent successfully."
    except smtplib.SMTPAuthenticationError:
        err = "❌ Authentication failed. If using Gmail, please use an App Password."
        logging.error(err)
        return False, err
    except smtplib.SMTPConnectError:
        err = f"❌ Connection failed. Could not connect to {SMTP_SERVER}."
        logging.error(err)
        return False, err
    except Exception as e:
        err = f"❌ SMTP error: {str(e)}"
        logging.error(err)
        return False, err

def send_build_notification(to_email, repo_url, status, logs):
    """Sends a build status notification."""
    repo_name = repo_url.split('/')[-1]
    subject = f"🚀 Build {status}: {repo_name}"
    
    color = "#22c55e" if status == "COMPLETED" else "#ef4444"
    logs_snippet = "".join(logs[-20:]) if logs else "No logs available"

    body = f"""
    <html>
    <body style="font-family: Arial, sans-serif; background-color: #0f172a; color: #e2e8f0; padding: 20px;">
        <div style="max-width: 600px; margin: auto; background: #1e293b; padding: 30px; border-radius: 12px; border: 1px solid #ef4444;">
            <h2 style="color: {color}; border-bottom: 2px solid {color}; padding-bottom: 10px;">
                Build {status}
            </h2>
            <p><b>Repository:</b> <a href="{repo_url}" style="color: #60a5fa;">{repo_url}</a></p>
            <p><b>Status:</b> <span style="color: {color}; font-weight: bold;">{status}</span></p>
            <hr style="border: 0.5px solid #334155; margin: 20px 0;">
            <h3>Recent Build Logs:</h3>
            <pre style="background: #0f172a; padding: 15px; border-radius: 8px; color: #94a3b8; font-size: 12px; overflow-x: auto; border: 1px solid #334155;">
{logs_snippet}
            </pre>
            <p style="font-size: 11px; color: #64748b; margin-top: 20px; text-align: center;">
                Sent via AI DevOps Platform
            </p>
        </div>
    </body>
    </html>
    """
    success, _ = send_email(to_email, subject, body)
    return success

def send_test_email(to_email):
    """Sends a test email to verify configuration."""
    subject = "🔬 AI DevOps Platform: SMTP Connection Test"
    body = """
    <html>
    <body style="font-family: Arial, sans-serif; background-color: #0f172a; color: #e2e8f0; padding: 20px;">
        <div style="max-width: 600px; margin: auto; background: #1e293b; padding: 30px; border-radius: 12px; border: 2px dashed #22c55e;">
            <h2 style="color: #22c55e;">✅ Connection Established</h2>
            <p>This is a test email from your AI DevOps Platform.</p>
            <p>If you received this, your SMTP configuration is working correctly!</p>
            <hr style="border: 0.5px solid #334155; margin: 20px 0;">
            <p style="font-size: 11px; color: #64748b; text-align: center;">
                Verified at: """ + smtplib.datetime.datetime.now().strftime("%Y-%m-%d %H:%M:%S") + """
            </p>
        </div>
    </body>
    </html>
    """
    return send_email(to_email, subject, body)
