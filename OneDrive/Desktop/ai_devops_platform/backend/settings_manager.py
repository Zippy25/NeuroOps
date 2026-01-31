import json
import os

SETTINGS_FILE = os.path.join(os.path.dirname(__file__), 'settings.json')

DEFAULT_SETTINGS = {
    # Visuals
    "theme_mode": "Dark (Cyberpunk)",
    "animation_speed": 1.0,
    
    # DevOps Controls
    "security_gates_enabled": True,    # Block builds on critical vulnerabilities
    "auto_remediation_enabled": False, # AI automatically fixes lint/security issues
    "chaos_mode_enabled": False,       # Randomly kill pods to test resilience
    "system_notifications": True,
    "auto_update": False
}

def load_settings():
    """Loads settings from the JSON file, or returns defaults if not found."""
    if not os.path.exists(SETTINGS_FILE):
        save_settings(DEFAULT_SETTINGS)
        return DEFAULT_SETTINGS
    
    try:
        with open(SETTINGS_FILE, 'r') as f:
            data = json.load(f)
            # Merge with defaults to ensure new keys are present
            return {**DEFAULT_SETTINGS, **data}
    except Exception:
        return DEFAULT_SETTINGS

def save_settings(new_settings: dict):
    """Saves the provided settings to the JSON file."""
    current = load_settings()
    updated = {**current, **new_settings}
    
    with open(SETTINGS_FILE, 'w') as f:
        json.dump(updated, f, indent=4)
    return updated
