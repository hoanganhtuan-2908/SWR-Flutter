import unittest, threading, json, urllib.request, urllib.error
from server import Handler, GROUPS, LOCK, ThreadingHTTPServer
class GroupTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.server=ThreadingHTTPServer(('127.0.0.1',0),Handler)
        cls.url='http://127.0.0.1:'+str(cls.server.server_port)
        threading.Thread(target=cls.server.serve_forever,daemon=True).start()
    @classmethod
    def tearDownClass(cls):
        cls.server.shutdown();cls.server.server_close()
    def call(self,path,d,token='',status=200):
        r=urllib.request.Request(self.url+'/api/'+path,json.dumps(d).encode(),{'Content-Type':'application/json','Authorization':'Bearer '+token})
        try:
            response=urllib.request.urlopen(r)
        except urllib.error.HTTPError as e: response=e
        with response:
            self.assertEqual(response.status,status)
            return json.load(response)
    def test_group_workflow(self):
        a=self.call('create',{'name':'A','group':'Da Lat','itinerary':'Day 1'}); c={'code':a['code']}; ta=a['token']
        b=self.call('join',{**c,'name':'B'});tb=b['token']
        self.assertEqual(len(b['members']),2)
        self.assertTrue(all('token' not in m for m in b['members']))
        self.call('state',c,'invalid',403)
        self.call('start',c,tb,403)
        self.call('share',c,tb,400)
        self.call('start',c,ta)
        pos={**c,'lat':11.95,'lon':108.44,'accuracy':10}
        self.call('location',pos,tb,403)
        self.call('share',c,tb)
        self.call('location',pos,tb)
        view=self.call('state',c,ta)
        self.assertEqual(view['members'][1]['loc']['lat'],11.95)
        self.call('stop',c,tb)
        self.assertIsNone(self.call('state',c,ta)['members'][1]['loc'])
        self.call('share',c,tb); self.call('location',pos,tb)
        with LOCK: GROUPS[a['code']]['members'][1]['loc']['at']-=61
        self.assertIsNone(self.call('state',c,ta)['members'][1]['loc'])
        self.call('end',c,ta)
        self.call('location',pos,tb,403)
        self.call('join',{**c,'name':'C'},status=400)
        self.call('leave',c,tb)
        self.assertEqual(len(self.call('state',c,ta)['members']),1)
if __name__=='__main__': unittest.main()
