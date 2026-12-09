"""DISA group GPS demo. Standard library only. Serve Flutter web + same-origin API."""
import json, math, secrets, time, threading, argparse
from pathlib import Path
from http.server import SimpleHTTPRequestHandler, ThreadingHTTPServer
from urllib.parse import urlsplit

ROOT = Path(__file__).resolve().parents[1] / 'build' / 'web'
GROUPS = {}
LOCK = threading.Lock()

def text(d, key, limit=120):
    v = d.get(key, '')
    if not isinstance(v, str) or not v.strip() or len(v) > limit:
        raise ValueError('Thông tin không hợp lệ: ' + key)
    return v.strip()

def member(name):
    return {'id': secrets.token_hex(8), 'token': secrets.token_urlsafe(32), 'name': name,
            'sharing': False, 'loc': None, 'seen': time.time()}

def cleanup(now):
    for code, g in list(GROUPS.items()):
        if now - g['created'] > 86400:
            del GROUPS[code]
            continue
        for m in g['members']:
            if now - m['seen'] > 60:
                m['sharing'] = False
                m['loc'] = None
            if m['loc'] and now - m['loc']['at'] > 60:
                m['loc'] = None

def snapshot(g, me):
    return {'code': g['code'], 'name': g['name'], 'itinerary': g['itinerary'], 'status': g['status'],
            'leader': g['leader'], 'me': me['id'], 'threshold': g['threshold'], 'now': time.time(),
            'members': [{k: m[k] for k in ('id','name','sharing','loc')} for m in g['members']]}

class Handler(SimpleHTTPRequestHandler):
    def __init__(self,*args,**kwargs):
        super().__init__(*args,directory=str(ROOT),**kwargs)
    def log_message(self, *args):
        pass # Never log credentials or location data.
    def send_json(self, status, data):
        b=json.dumps(data,ensure_ascii=False,allow_nan=False).encode()
        self.send_response(status); self.send_header('Content-Type','application/json; charset=utf-8')
        self.send_header('Cache-Control','no-store'); self.send_header('Content-Length',str(len(b)))
        self.end_headers(); self.wfile.write(b)
    def do_GET(self):
        if urlsplit(self.path).path == '/api/health':
            self.send_json(200,{'ok':True}); return
        if urlsplit(self.path).path.startswith('/api/'):
            self.send_json(404,{'error':'Không tìm thấy API'}); return
        super().do_GET()
    def do_POST(self):
        try:
            n=int(self.headers.get('Content-Length','0'))
            if n<1 or n>32000: raise ValueError('Dữ liệu không hợp lệ')
            d=json.loads(self.rfile.read(n))
            if not isinstance(d,dict): raise ValueError('Dữ liệu không hợp lệ')
            with LOCK:
                cleanup(time.time()); result=self.action(urlsplit(self.path).path,d)
            self.send_json(200,result)
        except PermissionError as e: self.send_json(403,{'error':str(e)})
        except (ValueError,KeyError,TypeError,OverflowError) as e: self.send_json(400,{'error':str(e)})
    def action(self,path,d):
        if path=='/api/create':
            if len(GROUPS)>=100: raise ValueError('Server demo đã đầy')
            m=member(text(d,'name',60)); code=secrets.token_hex(5).upper()
            g={'code':code,'name':text(d,'group',120),'itinerary':text(d,'itinerary',12000),
               'created':time.time(),'status':'waiting','leader':m['id'],'threshold':500,'members':[m]}
            GROUPS[code]=g
            return {**snapshot(g,m),'token':m['token']}
        if path=='/api/join':
            g=GROUPS.get(text(d,'code',20).upper())
            if not g or g['status']=='ended': raise ValueError('Mã nhóm không tồn tại hoặc chuyến đi đã kết thúc')
            if len(g['members'])>=30: raise ValueError('Nhóm đã đầy')
            m=member(text(d,'name',60)); g['members'].append(m)
            return {**snapshot(g,m),'token':m['token']}
        g=GROUPS.get(text(d,'code',20).upper())
        if not g: raise ValueError('Nhóm đã hết hạn hoặc server đã khởi động lại')
        token=self.headers.get('Authorization','').removeprefix('Bearer ')
        m=next((x for x in g['members'] if secrets.compare_digest(x['token'],token)),None)
        if not m: raise PermissionError('Bạn không có quyền truy cập nhóm')
        m['seen']=time.time()
        if path in ('/api/start','/api/end','/api/threshold') and m['id']!=g['leader']:
            raise PermissionError('Chỉ trưởng nhóm được thực hiện')
        if path=='/api/start':
            if g['status']!='waiting': raise ValueError('Không thể bắt đầu')
            g['status']='active'
        elif path=='/api/end':
            g['status']='ended'
            for x in g['members']: x.update(sharing=False,loc=None)
        elif path=='/api/threshold':
            v=d.get('threshold')
            if v not in (100,300,500,1000,5000): raise ValueError('Ngưỡng không hợp lệ')
            g['threshold']=v
        elif path=='/api/share':
            if g['status']!='active': raise ValueError('Chuyến đi chưa bắt đầu hoặc đã kết thúc')
            m.update(sharing=True,loc=None)
        elif path=='/api/stop': m.update(sharing=False,loc=None)
        elif path=='/api/location':
            if g['status']!='active' or not m['sharing']: raise PermissionError('Chia sẻ GPS đã dừng')
            lat,lon,acc=(float(d[k]) for k in ('lat','lon','accuracy'))
            if not all(map(math.isfinite,(lat,lon,acc))) or not (-90<=lat<=90 and -180<=lon<=180 and 0<=acc<=10000):
                raise ValueError('GPS không hợp lệ')
            m['loc']={'lat':lat,'lon':lon,'accuracy':acc,'at':time.time()}
        elif path=='/api/leave':
            if m['id']==g['leader']:
                g['status']='ended'
                for x in g['members']: x.update(sharing=False,loc=None)
            g['members'].remove(m)
            return {'ok':True}
        elif path!='/api/state': raise ValueError('API không tồn tại')
        return snapshot(g,m)

def sweep():
    while True:
        time.sleep(5)
        with LOCK: cleanup(time.time())

if __name__=='__main__':
    p=argparse.ArgumentParser(); p.add_argument('--port',type=int,default=8080); p.add_argument('--host',default='127.0.0.1'); a=p.parse_args()
    print(f'DISA GPS demo: http://{a.host}:{a.port}',flush=True)
    threading.Thread(target=sweep,daemon=True).start()
    ThreadingHTTPServer((a.host,a.port),Handler).serve_forever()
