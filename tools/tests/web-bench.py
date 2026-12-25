#!/usr/bin/env python3
"""Browser smoothness: page scrolling with pictures and shadows for 8 s. Prints frames/s and processor use. Run in the session to test."""
import gi,os,time,sys
gi.require_version('Gtk','4.0'); gi.require_version('WebKit','6.0'); from gi.repository import Gtk,WebKit,GLib
H='''<body style="margin:0;background:#222;color:#fff;font:20px sans-serif"><div id=a></div><script>
let h='';for(let i=0;i<300;i++)h+=`<div style="display:inline-block;width:280px;height:200px;margin:12px;border-radius:14px;box-shadow:0 4px 18px #000;background:linear-gradient(${i*13}deg,hsl(${i*31},70%,50%),#114)">Video ${i}<br>some text here</div>`;
a.innerHTML=h;let n=0,t0;function f(t){t0??=t;n++;scrollTo(0,(t-t0)*.9%9000);t-t0<8000?requestAnimationFrame(f):document.title='FPS '+(n/8).toFixed(1)}setTimeout(()=>requestAnimationFrame(f),2500)</script>'''
app=Gtk.Application(application_id='in.poco.bench'+str(os.getpid()))
def go(a):
    w=Gtk.ApplicationWindow(application=a,default_width=1200,default_height=680); v=WebKit.WebView(); w.set_child(v); w.present(); v.load_html(H,'about:blank')
    s=lambda: sum(map(int,open('/proc/stat').readline().split()[1:4])); b=s(); t=time.time()
    def done(v,_):
        T=v.get_title() or ''
        if T.startswith('FPS'): print(T,f'cpu {(s()-b)/100/(time.time()-t):.1f} cores',flush=True); a.quit()
    v.connect('notify::title',done); GLib.timeout_add_seconds(22,lambda: (print('timeout'),a.quit()))
app.connect('activate',go); app.run()
