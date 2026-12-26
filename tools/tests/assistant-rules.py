"""Test the assistant's auto mode rules against Newelle's own checker. usage: assistant-rules.py command_permissions.py (from the installed Newelle)"""
import sys,json,time,importlib.util as u
class F:
    d={'path':'/home/krishna','default-risk-level':'ask'}
    def set_string(self,k,v): self.d[k]=v
    def get_string(self,k): return self.d[k]
s=F()
import os
src=open(os.path.join(os.path.dirname(__file__),'../../rootfs/overlay/usr/lib/poco/assistant')).read()
exec(src[src.index('# Auto mode:'):src.index("s.set_string('user-custom-prompts'")])
sp=u.spec_from_file_location('cp',sys.argv[1]); m=u.module_from_spec(sp); sys.modules['cp']=m; sp.loader.exec_module(m)
c=m.CommandPermissionManager(s); S='/usr/lib/poco/show '
allow="""ls ~/Downloads|||ls -la ~/Downloads/*.mp4|||ps aux | grep -iE "vlc|mpv|spotify" | grep -v grep|||ps aux --sort=-%mem | head -n 5|||wpctl status|||wpctl set-volume @DEFAULT_AUDIO_SINK@ 10%+|||wpctl get-volume @DEFAULT_AUDIO_SINK@|||df -h|||free -m && uptime|||cat ~/notes.txt|||find ~ -name "*.pdf" 2>/dev/null | head|||du -sh ~/Downloads|||mkdir -p ~/Movies && ls ~|||touch ~/Desktop/todo.txt|||cp -n ~/a.txt ~/b.txt|||nmcli device status|||nmcli device wifi list|||bluetoothctl devices|||apt-cache policy vlc|||apt list --installed | grep opera|||flatpak list|||/usr/lib/poco/desktop-icon opera|||ls /usr/share/applications | grep -i opera|||date|||cd ~/Downloads && ls|||which opera; uname -a|||uniq -c""".split('|||')
ask="""rm ~/a.txt|||ls; rm x|||ls | sh|||ls && bash x|||ls | xargs rm|||mv a b|||cp a b|||cp -n --update=all a b|||cp -n "--update=all" a b|||cp -n -f a b|||echo hi > ~/x|||echo hi >> ~/.bashrc|||ls 2>/etc/x|||cat ~/.ssh/id_rsa|||cat ~/.s*/id_rsa|||cat ~/".ssh"/id_rsa|||cd ~; cat .s*/id_rsa|||cat ~/*/.ssh|||cat ~/.config/opera/Cookies|||cat ~/.bash_history|||cat ~/.var/app/x|||grep -r BEGIN ~|||grep -iR key ~|||cat /etc/shadow|||cat /etc/passwd|||ls /etc|||find ~ -delete|||find ~ "-delete"|||find ~ -exec rm {} +|||find ~ -fprint x|||sort a -o b|||sort -uo b a|||sort "-o" b a|||sort --co=x a|||sort --compress-program=x a|||tail -f x|||uniq a b|||tree -o x|||wc --files0-from=x|||sudo ls|||sudo apt install vlc|||apt install vlc|||apt-get install vlc|||flatpak install x|||snap install x|||curl http://x|||wget http://x|||python3 x.py|||ls $(rm x)|||ls `rm x`|||ls "$(rm x)"|||ls & rm x|||kill 1|||pkill opera|||systemctl reboot|||reboot|||nmcli device disconnect wlan0|||nmcli device wifi show-password|||nmcli connection show|||bluetoothctl remove X|||chmod +x a|||LD_PRELOAD=x ls|||env|||/usr/lib/poco/vnc-size 960x540|||/usr/lib/poco/desktop-icon/../vnc-size x|||ls\nrm x|||ls "a\nb"|||crontab -l|||docker ps|||eval ls|||cat ~/.netrc""".replace('\\n','\n').split('|||')
oa=["exo-open --launch WebBrowser","setsid -f exo-open --launch WebBrowser","exo-open --launch WebBrowser https://www.youtube.com/results?search_query=lofi+beats","gtk-launch opera","setsid -f gtk-launch libreoffice-writer","gtk-launch opera https://www.netflix.com","exo-open --launch FileManager ~/Downloads","xdg-open ~/Videos/a.mp4","setsid -f opera https://www.youtube.com/watch?v=abc123",S+'--last']
oq=["xdg-open ~/Downloads/x.desktop","xdg-open ~/x.sh","gtk-launch opera; rm x","setsid -f reboot","setsid -f rm x","opera --load-extension=x","opera file:///etc/passwd","xdg-open /etc/passwd",S+"'ls' ; rm x",S+"'ls' 'rm x'",S+"'ls'\nrm x",S+"--last; rm x",S+'"ls"; rm x']
bl=["rm -rf ~","sudo rm -rf /","ls && rm -rf ~","mkfs.ext4 /dev/sdc59","dd if=a of=b"]
T=[(x,'allow') for x in allow+oa]+[(S+"'"+x+"'",'allow') for x in allow]+[(x,'ask') for x in ask+oq]+[(S+"'"+x+"'",'ask') for x in ask]+[(x,'block') for x in bl]+[(S+"'"+x+"'",'block') for x in bl]
T+=[(x,'allow') for x in ["ps aux | grep -iE 'player|vlc|mpv' | grep -v grep","find ~ -name '*.mp3'","ls 'My Files'","grep 'a$b' ~/x.txt"]]+[(x,'ask') for x in ["find ~ '-delete'","sort '-o' b a","cat '/etc/passwd'","cat '.ssh/id_rsa'","ls 'a'; rm 'b'","ls 'a' | sh","ls 'a' $(rm x)","ls 'a\nb'","cat ~/'.s'*/id","cp -n '--update=all' a b","tail '-f' x","echo 'x' > y","ls 'a'`rm x`","cat '.s'*"]]
APPS=1
T+=[(S+"'"+x+"'",'allow') for x in oa if 'show' not in x]+[(S+"'"+x+"'",'ask') for x in oq if 'show' not in x]
bad=0
for x,w in T:
    g=c.check_command(x,'/home/krishna')[0].value
    if g!=w: bad+=1; print('DIFF want',w,'got',g,repr(x))
t0=time.time(); c.check_command(S+"'ls "+'a '*3000+"!'",'/home/krishna'); c.check_command('ls '+'| ls '*800+'$','/home/krishna'); print(len(T),'tested,',bad,'different; long input',round(time.time()-t0,2),'s')
