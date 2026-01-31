import urllib.request
import json

def main():
    try:
        resp = urllib.request.urlopen('http://127.0.0.1:8000/', timeout=5)
        body = resp.read().decode()
        print('Health:', body)
    except Exception as e:
        print('Backend not reachable:', e)

if __name__ == '__main__':
    main()
