"""Seeder data uji TixDesk QA via REST API + generator file uji lokal.

Pemakaian:
  python scripts/seed.py                 # seed API + generate oversize-6mb.pdf
  python scripts/seed.py --push-assets   # sekaligus push file assets ke /sdcard/Download/ HP via ADB
  python scripts/seed.py --assets-only   # hanya generate oversize-6mb.pdf tanpa memanggil API
"""

import argparse
import json
import os
import subprocess
import time
import urllib.request
import uuid

ROOT_DIR = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ASSETS_DIR = os.path.join(ROOT_DIR, 'assets')
DOCS_DIR = os.path.join(ROOT_DIR, 'docs')

BASE_URL = os.environ.get('TIXDESK_API_BASE', 'https://tixdeskbackend-development.up.railway.app/api').rstrip('/')
ADMIN_EMAIL = os.environ.get('TIXDESK_ADMIN_EMAIL', 'admin@gmail.com')
ADMIN_PASSWORD = os.environ.get('TIXDESK_ADMIN_PASSWORD', 'admin12345')
ENDUSER_EMAIL = os.environ.get('TIXDESK_ENDUSER_EMAIL', 'kiw@gmail.com')
ENDUSER_PASSWORD = os.environ.get('TIXDESK_ENDUSER_PASSWORD', 'kiw12345')
AGENT_NETWORK_EMAIL = os.environ.get('TIXDESK_AGENT_NETWORK_EMAIL', 'agent.network@gmail.com')
AGENT_NETWORK_PASSWORD = os.environ.get('TIXDESK_AGENT_NETWORK_PASSWORD', 'agent12345')


def ensure_oversize_pdf():
    os.makedirs(ASSETS_DIR, exist_ok=True)
    oversize_path = os.path.join(ASSETS_DIR, 'oversize-6mb.pdf')
    target_size = 6 * 1024 * 1024 + 512
    if os.path.exists(oversize_path) and os.path.getsize(oversize_path) >= target_size:
        print(f'[assets] oversize-6mb.pdf ready ({os.path.getsize(oversize_path)} bytes)')
        return oversize_path

    header = b'%PDF-1.4\n1 0 obj<</Type/Catalog/Pages 2 0 R>>endobj\n2 0 obj<</Type/Pages/Count 1/Kids[3 0 R]>>endobj\n3 0 obj<</Type/Page/Parent 2 0 R/MediaBox[0 0 612 792]>>endobj\n% '
    footer = b'\n%%EOF\n'
    pad_len = max(0, target_size - len(header) - len(footer))
    with open(oversize_path, 'wb') as f:
        f.write(header)
        f.write(b'0' * pad_len)
        f.write(footer)
    print(f'[assets] generated oversize-6mb.pdf ({os.path.getsize(oversize_path)} bytes)')
    return oversize_path


def push_assets_to_device():
    for fname in ('sample.png', 'sample.jpg', 'sample.pdf', 'oversize-6mb.pdf'):
        fpath = os.path.join(ASSETS_DIR, fname)
        if os.path.exists(fpath):
            res = subprocess.run(['adb', 'push', fpath, f'/sdcard/Download/{fname}'], capture_output=True, text=True)
            if res.returncode == 0:
                print(f'[adb] pushed {fname} -> /sdcard/Download/{fname}')
            else:
                print(f'[adb] failed to push {fname}: {res.stderr.strip()}')


def post_json(path, data, token=None):
    url = BASE_URL + path
    body = json.dumps(data).encode('utf-8')
    headers = {'Content-Type': 'application/json'}
    if token:
        headers['Authorization'] = 'Bearer ' + token
    req = urllib.request.Request(url, data=body, headers=headers)
    with urllib.request.urlopen(req) as resp:
        return json.loads(resp.read().decode('utf-8'))


def get_json(path, token=None):
    url = BASE_URL + path
    headers = {}
    if token:
        headers['Authorization'] = 'Bearer ' + token
    req = urllib.request.Request(url, headers=headers)
    with urllib.request.urlopen(req) as resp:
        return json.loads(resp.read().decode('utf-8'))


def post_multipart(path, fields, files, token=None):
    url = BASE_URL + path
    boundary = '----WebKitFormBoundary' + uuid.uuid4().hex
    body = bytearray()
    for k, v in fields.items():
        body.extend(f'--{boundary}\r\nContent-Disposition: form-data; name="{k}"\r\n\r\n{v}\r\n'.encode('utf-8'))
    for k, (fname, fpath, ctype) in files.items():
        with open(fpath, 'rb') as f:
            fdata = f.read()
        body.extend(f'--{boundary}\r\nContent-Disposition: form-data; name="{k}"; filename="{fname}"\r\nContent-Type: {ctype}\r\n\r\n'.encode('utf-8'))
        body.extend(fdata)
        body.extend(b'\r\n')
    body.extend(f'--{boundary}--\r\n'.encode('utf-8'))
    headers = {'Content-Type': f'multipart/form-data; boundary={boundary}'}
    if token:
        headers['Authorization'] = 'Bearer ' + token
    req = urllib.request.Request(url, data=bytes(body), headers=headers)
    with urllib.request.urlopen(req) as resp:
        return json.loads(resp.read().decode('utf-8'))


def seed_api():
    out = {'apiBase': BASE_URL}

    adm = post_json('/auth/login', {'email': ADMIN_EMAIL, 'password': ADMIN_PASSWORD})
    adm_token = adm['token']
    out['adminUser'] = {'email': ADMIN_EMAIL, 'role': adm['user']['role']}
    print('[1] admin login OK, role =', adm['user']['role'])

    time.sleep(1)
    divs = get_json('/divisions', adm_token)
    data_divs = divs if isinstance(divs, list) else divs.get('data', [])
    print(f'[2] found {len(data_divs)} divisions')
    for d in data_divs:
        print('   -', d['id'], d['name'])
    out['divisions'] = data_divs

    it_div = next((d for d in data_divs if 'IT' in d['name']), data_divs[0])
    other_div = next((d for d in data_divs if 'Network' in d['name']), None)
    if not other_div:
        other_div = next((d for d in data_divs if d['id'] != it_div['id']), None)

    time.sleep(1)
    users = get_json('/users', adm_token)
    user_list = users if isinstance(users, list) else users.get('data', [])

    agent_net = next((u for u in user_list if u['email'] == AGENT_NETWORK_EMAIL), None)
    if not agent_net and other_div:
        try:
            agent_net = post_json('/users/agent', {
                'name': 'Agent Network',
                'email': AGENT_NETWORK_EMAIL,
                'password': AGENT_NETWORK_PASSWORD,
                'divisionId': other_div['id'],
            }, adm_token)
            print(f'[3] {AGENT_NETWORK_EMAIL} created in {other_div["name"]}')
        except Exception as e:
            print(f'[3] {AGENT_NETWORK_EMAIL} creation failed:', e)
    elif agent_net:
        print(f'[3] {AGENT_NETWORK_EMAIL} exists in {agent_net.get("divisionName")}')

    time.sleep(2)
    kiw = post_json('/auth/login', {'email': ENDUSER_EMAIL, 'password': ENDUSER_PASSWORD})
    kiw_token = kiw['token']
    print('[4] end-user login OK')

    created = []
    for i in range(1, 11):
        try:
            t = post_multipart('/tickets', {
                'Title': f'QA SEED AUTO TICKET {i}',
                'Description': f'Deskripsi seed otomatis {i} untuk testing pagination & state machine.',
                'Category': 'Hardware',
                'Priority': 'Low' if i <= 5 else 'Medium',
            }, {}, kiw_token)
            created.append(t if isinstance(t, dict) else t.get('data', {}))
        except Exception as e:
            print(f'[5] ticket {i} failed:', e)
            break
        time.sleep(0.3)
    print(f'[5] created {len(created)} tickets')
    out['seedTickets'] = created

    time.sleep(1)
    pdf_path = os.path.join(ASSETS_DIR, 'sample.pdf')
    if os.path.exists(pdf_path):
        try:
            pdf_res = post_multipart('/tickets', {
                'Title': 'QA TIKET WITH PDF ATTACHMENT',
                'Description': 'Tiket ini memiliki lampiran PDF sample untuk diverifikasi pada TC-MOB-022.',
                'Category': 'Hardware',
                'Priority': 'High',
            }, {'File': ('sample.pdf', pdf_path, 'application/pdf')}, kiw_token)
            out['pdfTicket'] = pdf_res
            print('[6] pdf ticket created OK')
        except Exception as e:
            print('[6] pdf ticket failed:', e)

    os.makedirs(DOCS_DIR, exist_ok=True)
    result_path = os.path.join(DOCS_DIR, 'seed-result.json')
    with open(result_path, 'w', encoding='utf-8') as f:
        json.dump(out, f, indent=2)
    print(f'ALL SEEDING COMPLETED -> {result_path}')


def main():
    parser = argparse.ArgumentParser(description='TixDesk QA test data & asset seeder')
    parser.add_argument('--assets-only', action='store_true', help='Generate oversize-6mb.pdf only without calling API')
    parser.add_argument('--push-assets', action='store_true', help='Push sample assets to /sdcard/Download via adb')
    args = parser.parse_args()

    ensure_oversize_pdf()
    if args.push_assets:
        push_assets_to_device()
    if not args.assets_only:
        seed_api()


if __name__ == '__main__':
    main()
