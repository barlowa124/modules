#!/usr/bin/env python3
"""Single-shot Wave quota probe: submit one build, poll briefly, print verdict."""
import json
import os
import sys
import time
import urllib.error
import urllib.request

WAVE = 'https://wave.seqera.io'
JOB = os.path.join(os.path.dirname(__file__), 'jobs',
                   sorted(os.listdir(os.path.join(os.path.dirname(__file__), 'jobs')))[0])


def req(method, url, body=None, timeout=90):
    data = json.dumps(body).encode() if body is not None else None
    r = urllib.request.Request(
        url, method=method, data=data,
        headers={'Content-Type': 'application/json',
                 'User-Agent': 'nf-core-modules-containers/2.0'})
    try:
        with urllib.request.urlopen(r, timeout=timeout) as resp:
            return resp.status, resp.read().decode()
    except urllib.error.HTTPError as e:
        return e.code, e.read().decode()[:400]


def main():
    job = json.load(open(JOB))
    payload = {
        'packages': {'type': 'CONDA', 'environment': job['env_b64']},
        'containerPlatform': 'linux/amd64',
        'freeze': True,
        'buildTemplate': 'conda/pixi:v1',
        'basePackages': 'conda-forge::procps conda-forge::gzip',
        'format': 'docker',
        'nameStrategy': 'imageSuffix',
    }
    st, body = req('POST', f'{WAVE}/v1alpha2/container', payload)
    print('SUBMIT_HTTP', st)
    print('SUBMIT_BODY', body[:600])
    if st in (429,):
        print('VERDICT quota-dead')
        return
    try:
        meta = json.loads(body)
    except Exception:
        print('VERDICT unparseable')
        return
    rid = meta.get('requestId') or ''
    if meta.get('cached') or meta.get('status') == 'DONE':
        print('VERDICT cached-or-done', meta.get('targetImage'))
        return
    if not rid:
        print('VERDICT no-request-id')
        return
    print('REQUEST_ID', rid)
    deadline = time.time() + 480
    while time.time() < deadline:
        st, body = req('GET', f'{WAVE}/v1alpha2/container/{rid}/status')
        try:
            s = json.loads(body)
        except Exception:
            s = {}
        print('POLL', s.get('status'), s.get('succeeded'),
              (s.get('reason') or '')[:120])
        if s.get('status') == 'DONE':
            print('VERDICT build-done', s.get('succeeded'))
            return
        if s.get('status') in ('FAILED', 'ABORTED'):
            print('VERDICT build-failed', s.get('reason'))
            return
        time.sleep(15)
    print('VERDICT still-running-at-timeout')


if __name__ == '__main__':
    main()
# trigger
