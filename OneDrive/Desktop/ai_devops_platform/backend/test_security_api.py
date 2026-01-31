import requests
import json
import time

def test_security_api():
    base_url = "http://127.0.0.1:8000"
    print(f"Testing Security Scan API at {base_url}/scan-security...")
    
    try:
        start_time = time.time()
        response = requests.get(f"{base_url}/scan-security", timeout=60)
        duration = time.time() - start_time
        
        print(f"Status Code: {response.status_code}")
        print(f"Response Time: {duration:.2f}s")
        
        if response.status_code == 200:
            data = response.json()
            print("\n--- Scan Results ---")
            print(f"Status: {data.get('status')}")
            print(f"Summary: {data.get('summary')}")
            print(f"Total Files Scanned: {data.get('total_files_scanned')}")
            
            logs = data.get('logs', [])
            print(f"Log Entries: {len(logs)}")
            if logs:
                print("First 3 logs:")
                for log in logs[:3]:
                    print(f"  > {log}")
            
            findings = data.get('findings', [])
            print(f"Findings Found: {len(findings)}")
            if findings:
                print("First finding:")
                print(f"  File: {findings[0].get('file')}")
                print(f"  Issue: {findings[0].get('issue')}")
                print(f"  Severity: {findings[0].get('severity')}")
        else:
            print(f"Error Response: {response.text}")
            
    except Exception as e:
        print(f"An error occurred: {e}")

if __name__ == "__main__":
    test_security_api()
