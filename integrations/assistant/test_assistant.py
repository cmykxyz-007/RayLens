import base64, io, json, os, subprocess, sys, tempfile, unittest
from contextlib import redirect_stdout, redirect_stderr
from pathlib import Path
from unittest.mock import patch


class Safety(unittest.TestCase):
    def setUp(self):
        import raylens_assistant as app
        self.app = app
        temp = tempfile.TemporaryDirectory(dir='.')
        self.addCleanup(temp.cleanup)
        self.image = Path(temp.name) / 'demo.png'
        self.image.write_bytes(base64.b64decode('iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNk+A8AAQUBAScY42YAAAAASUVORK5CYII='))
        self.args = ['ask', '--local-vision', '--model', 'demo:1', str(self.image)]
        self.tags = {'models': [{'name':'demo:1', 'size':1000000000, 'details':{'format':'gguf'}}]}
        self.show = {'capabilities':['vision'], 'details':{'format':'gguf'}, 'model_info':{'general.architecture':'demo'}}
        self.answer: dict = {'done':True, 'message':{'content':'Rojo.\x1b'}}

    def invoke(self, args):
        out = io.StringIO()
        with redirect_stdout(out), redirect_stderr(io.StringIO()):
            code = self.app.main(args)
        return code, out.getvalue()

    def test_vision(self):
        with patch.object(self.app, 'api', side_effect=[self.tags, self.show, self.answer]) as api:
            self.assertEqual(self.invoke(self.args+['¿Color?', '--lang','es']), (0,'Rojo.\n'))
            self.assertEqual([c.args[0] for c in api.call_args_list], ['/api/tags','/api/show','/api/chat'])
            payload = api.call_args.args[1]
            self.assertNotIn(str(self.image),str(payload))
            self.assertIn('Spanish',payload['messages'][0]['content'])
            self.assertEqual(base64.b64decode(payload['messages'][1]['images'][0]),self.image.read_bytes())

    def test_reject_model(self):
        for show in [dict(self.show,remote_host='example.invalid'),dict(self.show,remote_model='alias'),dict(self.show,capabilities=['completion']),{}]:
            with patch.object(self.app,'api',side_effect=[self.tags,show]) as api:
                self.assertEqual(self.invoke(self.args)[0],1)
                self.assertEqual(api.call_count,2)
        with patch.object(self.app,'api',return_value=self.tags) as api:
            for model in ['demo:cloud','cloud-demo:1','host.invalid/demo:1','unknown:1']:
                self.assertEqual(self.invoke(self.args[:3]+[model,str(self.image)])[0],1)
            self.assertEqual(api.call_count,1)

    def test_bad_input(self):
        with patch.object(self.app,'api') as api:
            for value in ['https://example.invalid/a.png',r'\\server\share\a.png','//server/a.png']:
                self.assertEqual(self.invoke(self.args[:-1]+[value])[0],1)
            self.image.write_bytes(b'not an image')
            self.assertEqual(self.invoke(self.args)[0],1)
            api.assert_not_called()

    def test_no_redirect_or_proxy(self):
        with patch.dict(os.environ,HTTP_PROXY='http://example.invalid',OLLAMA_HOST='example.invalid'), patch('http.client.HTTPConnection') as conn:
            conn.return_value.getresponse.return_value.status = 307
            self.assertEqual(self.invoke(['models'])[0],1)
            self.assertEqual(conn.call_args.args,('127.0.0.1',11434))
            self.assertEqual(conn.call_count,1)
            self.assertEqual(conn.return_value.request.call_count,1)

    def test_manual_handoff(self):
        with patch.object(self.app,'api',side_effect=[self.tags,self.show,self.answer]), patch('subprocess.run') as proc:
            code, out = self.invoke(self.args+['--handoff','What color?'])
            self.assertEqual(code,0)
            self.assertEqual(json.loads(out), {'schema':'raylens.review.v1','untrusted_answer':'Rojo.', 'language':'en','actions_allowed':False})
            proc.assert_not_called()

    def test_voice(self):
        for lang, voice in [('es','Paulina'),('en','Samantha')]:
            with patch('sys.platform','darwin'), patch('subprocess.run') as proc, patch.object(self.app,'api',side_effect=[self.tags,self.show,self.answer]):
                self.answer['message']['content'] = '-o fake [[rate 999]]'
                self.assertEqual(self.invoke(self.args+['--speak','--lang',lang])[0],0)
                self.assertEqual(proc.call_args.args[0],['/usr/bin/say','-v',voice])
                self.assertNotIn('[[',proc.call_args.kwargs['input'])
                self.assertFalse(proc.call_args.kwargs.get('shell',False))

    def test_refuse_tool_calls(self):
        self.answer['message']['tool_calls'] = ['click']
        with patch.object(self.app,'api',side_effect=[self.tags,self.show,self.answer]), patch('subprocess.run') as proc:
            self.assertEqual(self.invoke(self.args),(1,''))
            proc.assert_not_called()

    def test_bad_size(self):
        with self.image.open('ab') as file:
            file.truncate(8388609)
        with patch.object(self.app,'api') as api:
            self.assertEqual(self.invoke(self.args)[0],1)
            api.assert_not_called()

    def test_default_off(self):
        p = subprocess.run([sys.executable, '-B', 'raylens_assistant.py', 'ask', 'demo.png', 'What?'], capture_output=True, text=True)
        self.assertEqual(p.returncode, 2)
        self.assertIn('--local-vision', p.stderr)
