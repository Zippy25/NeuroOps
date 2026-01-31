import subprocess
import os

def test():
    print(f"PATH: {os.environ.get('PATH')}")
    print(f"USERPROFILE: {os.environ.get('USERPROFILE')}")
    try:
        out = subprocess.check_output(["kubectl", "get", "nodes", "--no-headers"], stderr=subprocess.STDOUT, timeout=10).decode()
        print(f"SUCCESS: {out}")
    except subprocess.CalledProcessError as e:
        print(f"ERROR: {e.output.decode()}")
    except Exception as e:
        print(f"UNEXPECTED: {e}")

if __name__ == "__main__":
    test()
