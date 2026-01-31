import urllib.request, json, time

BASE = 'http://127.0.0.1:8000'

def post(path, payload):
    req = urllib.request.Request(BASE + path, data=json.dumps(payload).encode('utf-8'), headers={'Content-Type':'application/json'})
    return json.loads(urllib.request.urlopen(req, timeout=10).read().decode())

def get(path):
    return json.loads(urllib.request.urlopen(BASE + path, timeout=10).read().decode())

def main():
    print('Creating broken repo...')
    payload={'repo_url':'https://github.com/test/broken-e2e','files':[{'filename':'main.py','content':'print("hello'},{'filename':'lib.py','content':'def f():\n    return 1'}]}
    print(post('/workspace/create-repo', payload))

    print('Starting pipeline...')
    print(post('/start-pipeline', {'repo_url':'https://github.com/test/broken-e2e'}))

    print('Polling for AWAITING_OVERRIDE...')
    for i in range(60):
        st = get('/pipeline-status')
        print(i, st.get('status'))
        if st.get('status') == 'AWAITING_OVERRIDE':
            print('Error files:', st.get('error_files'))
            break
        if st.get('status') in ('COMPLETED','FAILED'):
            print('Pipeline ended prematurely:', st)
            return
        time.sleep(1)

    print('Applying fix to main.py...')
    fixed = 'print("hello")\n'
    print(post('/pipeline/apply-fix', {'repo_url':'https://github.com/test/broken-e2e','file':'main.py','content':fixed}))

    print('Polling for completion...')
    for i in range(60):
        st = get('/pipeline-status')
        print(i, st.get('status'))
        if st.get('status') in ('COMPLETED','FAILED'):
            print('Final:', st)
            break
        time.sleep(1)

    print('Listing builds for broken-e2e')
    print(urllib.request.urlopen(BASE + '/repo/broken-e2e/builds').read().decode())

if __name__ == '__main__':
    main()
