"""Print the last chats of the TV assistant (Newelle), keys removed. Runs on the phone: tools/poco chats [N] [WORD]"""
import os,pickle,re,sys
class U(pickle.Unpickler):
    def find_class(s,m,n):
        class X:
            def __init__(s,*a,**k): pass
            def __setstate__(s,d): s.__dict__.update(d if isinstance(d,dict) else {'st':d})
        return X
b=os.path.expanduser('~/.var/app/io.github.qwersyk.Newelle/'); f=[p for p in ('datachats.pkl','data/chats.pkl') if os.path.exists(b+p)][0]
d=U(open(b+f,'rb')).load(); c=d if isinstance(d,list) else d.get('chats',d); c=c if isinstance(c,list) else list(c.values())
n=int(sys.argv[1]); W=sys.argv[2] if len(sys.argv)>2 else ''
hit=[x for x in c if isinstance(x,dict) and any(W in str(m.get('Message')) for m in x.get('chat',[]))][-n:]
for x in hit:
    print('==== CHAT',x.get('name'))
    for m in x['chat']:
        t=re.sub(r'AIza[\w-]+|AQ\.[\w.-]+','<key>',str(m.get('Message'))); t=re.sub(r', "id": "[^"]*"|, ?"thought_signature": "[^"]*"','',t); t=re.sub(r'\s*\n\s*',' / ',t)
        print('##',(m.get('User') or '')[:9],'|',t if len(t)<1500 else t[:1100]+' ... '+t[-140:])
