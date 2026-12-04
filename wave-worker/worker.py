#!/usr/bin/env python3
"""Wave container-build relay worker. Runs on a Colab runtime.

Watches /tmp/wave_jobs/*.json for {"id":..., "env_b64":...} files, builds the
four Wave container targets (docker/singularity x amd64/arm64) plus the two
conda lock files, and writes /tmp/wave_results/<id>.json.
"""
import base64
import json
import os
import threading
import time
import urllib.error
import urllib.parse
import urllib.request
from concurrent.futures import ThreadPoolExecutor

JOBS = os.environ.get('WW_JOBS', '/tmp/wave_jobs')
RESULTS = os.environ.get('WW_RESULTS', '/tmp/wave_results')
DONE_DIR = os.environ.get('WW_DONE', '/tmp/wave_done')
WAVE = 'https://wave.seqera.io'
PLATFORMS = ['linux/amd64', 'linux/arm64']
SYSTEMS = [('docker', 'docker'), ('singularity', 'sif')]
JOB_WORKERS = int(os.environ.get('WW_JOB_WORKERS', '4'))
POLL_S = 5
BUILD_TIMEOUT = 2400

os.makedirs(JOBS, exist_ok=True)
os.makedirs(RESULTS, exist_ok=True)
os.makedirs(DONE_DIR, exist_ok=True)
LOG = open('/tmp/ww.log', 'a', buffering=1)
_log_lock = threading.Lock()


def log(*a):
    with _log_lock:
        print(time.strftime('%m-%d %H:%M:%S'), *a, file=LOG, flush=True)


def req(method, url, body=None, timeout=90, retries=10):
    data = json.dumps(body).encode() if body is not None else None
    last = None
    attempt = 0
    while True:
        attempt += 1
        r = urllib.request.Request(
            url, method=method, data=data,
            headers={'Content-Type': 'application/json',
                     'User-Agent': 'nf-core-modules-containers/2.0'})
        try:
            with urllib.request.urlopen(r, timeout=timeout) as resp:
                text = resp.read().decode()
                st = text.strip()
                if st[:1] in '{[':
                    try:
                        return json.loads(text)
                    except json.JSONDecodeError:
                        return text
                return text
        except urllib.error.HTTPError as e:
            last = e
            detail = ''
            try:
                detail = e.read().decode()[:200]
            except Exception:
                pass
            if e.code == 429:
                # anonymous quota refills slowly; wait it out (cap ~6h per call)
                wait = min(20 + attempt * 7, 300)
                log('429', method, url.split('seqera.io')[-1],
                    'sleep', wait, 'attempt', attempt, detail[:80])
                time.sleep(wait)
                continue
            if e.code >= 500 and attempt < retries:
                time.sleep(5 * attempt)
                continue
            raise RuntimeError(f'HTTP {e.code} {url}: {detail}') from e
        except Exception as e:
            last = e
            if attempt < retries:
                time.sleep(4)
                continue
            raise
    raise last


def await_build(rid):
    deadline = time.time() + BUILD_TIMEOUT
    last_uri = ''
    while time.time() < deadline:
        st = req('GET', f'{WAVE}/v1alpha2/container/{rid}/status')
        last_uri = st.get('detailsUri') or last_uri
        status = st.get('status')
        if status == 'DONE':
            if st.get('succeeded') is False:
                raise RuntimeError(
                    f"build {rid} failed: {st.get('reason', '?')}. log: {last_uri}")
            return
        if status in ('FAILED', 'ABORTED'):
            raise RuntimeError(
                f"build {rid} {status}: {st.get('reason', '?')}. log: {last_uri}")
        time.sleep(POLL_S)
    raise TimeoutError(f'build {rid} timeout. log: {last_uri}')


def build_one(fmt, platform, env_b64):
    payload = {
        'packages': {'type': 'CONDA', 'environment': env_b64},
        'containerPlatform': platform,
        'freeze': True,
        'buildTemplate': 'conda/pixi:v1',
        'basePackages': 'conda-forge::procps conda-forge::gzip',
        'format': fmt,
        'nameStrategy': 'imageSuffix',
    }
    meta = req('POST', f'{WAVE}/v1alpha2/container', payload)
    rid = meta.get('requestId') or ''
    cached = bool(meta.get('cached'))
    final = cached or meta.get('status') == 'DONE'
    if rid and not final:
        await_build(rid)
    if meta.get('succeeded') is False:
        raise RuntimeError(f"submit failed: {meta.get('reason', '?')}")
    image = meta.get('targetImage') or meta.get('containerImage') or ''
    if not image:
        raise RuntimeError('no image in response: ' + json.dumps(meta)[:300])
    return {
        'name': image,
        'build_id': meta.get('buildId') or '',
        'scan_id': meta.get('scanId') or '',
        'cached': cached,
    }


def sif_https(image):
    try:
        insp = req('POST', f'{WAVE}/v1alpha1/inspect',
                   {'containerImage': image})
        layers = insp.get('container', {}).get('manifest', {}).get('layers', [])
        for layer in layers:
            mt = layer.get('mediaType', '')
            dg = layer.get('digest', '')
            if mt.endswith('.sif') and dg:
                d = dg.replace('sha256:', '')
                return ('https://community-cr-prod.seqera.io/docker/registry/'
                        f'v2/blobs/sha256/{d[:2]}/{d}/data')
    except Exception as e:
        log('inspect fail', image[:80], str(e)[:120])
    return ''


def conda_lock(build_id):
    url = (f'{WAVE}/v1alpha1/builds/'
           f'{urllib.parse.quote(build_id, safe="")}/condalock')
    return req('GET', url, timeout=60)


def process(job_path):
    job = json.load(open(job_path))
    jid = job['id']
    env_b64 = job['env_b64']
    res = {'id': jid,
           'containers': {'docker': {}, 'singularity': {}, 'conda': {}},
           'errors': []}
    t0 = time.time()
    # Submit in priority order (amd64 docker first) with a stagger so scarce
    # quota slots go to the critical targets before optional arm64 builds.
    order = [('docker', 'docker', 'linux/amd64'),
             ('singularity', 'sif', 'linux/amd64'),
             ('docker', 'docker', 'linux/arm64'),
             ('singularity', 'sif', 'linux/arm64')]
    with ThreadPoolExecutor(4) as ex:
        futs = {}
        for i, (sysname, fmt, plat) in enumerate(order):
            if i:
                time.sleep(3)
            futs[ex.submit(build_one, fmt, plat, env_b64)] = (sysname, plat)
        for fut, (sysname, plat) in futs.items():
            try:
                b = fut.result()
                entry = {'name': b['name'], 'build_id': b['build_id']}
                if sysname == 'docker':
                    entry['scan_id'] = b['scan_id']
                res['containers'][sysname][plat] = entry
                if sysname == 'singularity':
                    h = sif_https(b['name'])
                    if h:
                        res['containers'][sysname][plat]['https'] = h
            except Exception as e:
                res['errors'].append(f'{sysname}/{plat}: {str(e)[:300]}')
                log(jid, 'ERR', sysname, plat, str(e)[:160])
    for plat in PLATFORMS:
        d = res['containers']['docker'].get(plat)
        if not d or not d.get('build_id'):
            continue
        try:
            lock = conda_lock(d['build_id'])
            res['containers']['conda'][plat] = {'lock_text': lock}
        except Exception as e:
            res['errors'].append(f'conda/{plat}: {str(e)[:200]}')
            log(jid, 'LOCK-ERR', plat, str(e)[:120])
    if 'linux/amd64' not in res['containers'].get('docker', {}):
        res['fatal'] = 'docker amd64 build failed'
    out = f'{RESULTS}/{jid}.json'
    tmp = out + '.tmp'
    with open(tmp, 'w') as f:
        json.dump(res, f)
    os.replace(tmp, out)
    open(f'{DONE_DIR}/{jid}', 'w').write('1')
    log('DONE', jid, f'{time.time()-t0:.0f}s',
        'errors:', len(res['errors']),
        'docker:', sorted(res['containers']['docker']))


def main():
    log('worker start, jobs dir', JOBS)
    inflight = {}
    ex = ThreadPoolExecutor(JOB_WORKERS)
    while True:
        try:
            names = sorted(os.listdir(JOBS))
        except OSError:
            names = []
        for name in names:
            if not name.endswith('.json') or name == 'members.json':
                continue
            jid = name[:-5]
            if jid in inflight or os.path.exists(f'{RESULTS}/{jid}.json'):
                continue
            path = os.path.join(JOBS, name)
            inflight[jid] = ex.submit(process, path)
            log('submitted', jid, 'inflight', len(inflight))
        # reap finished
        for jid in list(inflight):
            f = inflight[jid]
            if f.done():
                try:
                    f.result()
                except Exception as e:
                    log('JOB-CRASH', jid, str(e)[:200])
                    # write a fatal result so local side stops waiting
                    res = {'id': jid, 'containers': {'docker': {},
                           'singularity': {}, 'conda': {}},
                           'errors': [f'worker crash: {str(e)[:300]}'],
                           'fatal': 'worker crash'}
                    with open(f'{RESULTS}/{jid}.json', 'w') as fh:
                        json.dump(res, fh)
                    open(f'{DONE_DIR}/{jid}', 'w').write('1')
                del inflight[jid]
        time.sleep(2)


if __name__ == '__main__':
    main()
