import requests
import json

def test_artifacts_api():
    base_url = "http://127.0.0.1:8000"
    print(f"Testing Artifacts Hub API at {base_url}/artifacts...")
    
    try:
        response = requests.get(f"{base_url}/artifacts", timeout=10)
        print(f"Status Code: {response.status_code}")
        
        if response.status_code == 200:
            data = response.json()
            print(f"Found {len(data)} artifacts.")
            if data:
                print("\n--- First Artifact Sample ---")
                first = data[0]
                name = first.get('name')
                print(f"Name: {name}")
                print(f"Type: {first.get('type')}")
                
                # Test Download
                print(f"\nTesting Download for {name}...")
                dl_res = requests.get(f"{base_url}/artifacts/download/{name}")
                if dl_res.status_code == 200:
                    print(f"Download OK. Content Length: {len(dl_res.content)} bytes")
                else:
                    print(f"Download Failed: {dl_res.status_code}")
                    
                # Test Scan
                print(f"\nTesting Scan for {name}...")
                scan_res = requests.get(f"{base_url}/artifacts/scan/{name}")
                if scan_res.status_code == 200:
                    scan_data = scan_res.json()
                    print(f"Scan Status: {scan_data.get('status')}")
                    if scan_data.get('findings'):
                        print(f"Findings: {len(scan_data.get('findings'))}")
                else:
                    print(f"Scan Failed: {scan_res.status_code}")
        else:
            print(f"Error: {response.text}")
            
    except Exception as e:
        print(f"An error occurred: {e}")

if __name__ == "__main__":
    test_artifacts_api()
