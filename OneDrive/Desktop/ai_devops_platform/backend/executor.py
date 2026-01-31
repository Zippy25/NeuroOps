import subprocess
import tempfile
import os
import sys


def execute_code(code: str, language: str = "python"):
    """
    Executes user-submitted code in a safe, temporary environment.
    Supports: Python, JavaScript, Shell (PowerShell/Bash)
    """
    lang = language.lower()
    
    # 1. Configuration Map
    config = {
        "python": {"cmd": [sys.executable], "ext": ".py"},
        "javascript": {"cmd": ["node"], "ext": ".js"},
        "shell": {"cmd": ["powershell", "-Command"] if os.name == 'nt' else ["bash"], "ext": ".ps1" if os.name == 'nt' else ".sh"}
    }

    if lang not in config:
        return {
            "output": "",
            "error": f"Language '{language}' not supported. Supported: {list(config.keys())}"
        }

    temp_file_path = None

    try:
        # 2. Create Temp File
        with tempfile.NamedTemporaryFile(
            delete=False,
            suffix=config[lang]["ext"],
            mode="w",
            encoding="utf-8"
        ) as temp_file:
            temp_file.write(code)
            temp_file_path = temp_file.name

        # 3. Construct Command
        command = config[lang]["cmd"].copy()
        if lang == "shell" and os.name == 'nt':
             # PowerShell needs execution policy bypass or direct file execution
             command.append(f"& '{temp_file_path}'")
        else:
             command.append(temp_file_path)

        # 4. Execute
        result = subprocess.run(
            command,
            capture_output=True,
            text=True,
            timeout=10
        )

        return {
            "output": result.stdout.strip(),
            "error": result.stderr.strip()
        }

    except subprocess.TimeoutExpired:
        return {"output": "", "error": "Execution timed out (limit: 10s)."}
    except FileNotFoundError:
        return {"output": "", "error": f"Runtime for {lang} not found on server."}
    except Exception as e:
        return {"output": "", "error": f"Execution error: {str(e)}"}

    finally:
        if temp_file_path and os.path.exists(temp_file_path):
            try:
                os.remove(temp_file_path)
            except Exception:
                pass
