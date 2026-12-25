package in.local.ubuntuhome;
import android.app.Activity; import android.content.*; import android.os.Bundle; import android.view.Gravity; import android.widget.*;
/** Home opens Ubuntu (Termux:X11). The Phone button in the Ubuntu dock (extra menu=true) shows this small menu. */
public class Home extends Activity {
  LinearLayout box;
  protected void onCreate(Bundle b){ super.onCreate(b);
    box=new LinearLayout(this); box.setOrientation(LinearLayout.VERTICAL); box.setGravity(Gravity.CENTER); box.setPadding(80,80,80,80); box.setBackgroundColor(0xFF2C001E);
    add("Ubuntu","com.termux.x11","com.termux.x11.MainActivity"); add("Phone","com.google.android.dialer",null); add("Messages","com.google.android.apps.messaging",null);
    add("Settings","com.android.settings","com.android.settings.MainSettings"); add("Termux","com.termux","com.termux.app.TermuxActivity"); add("Magisk","com.topjohnwu.magisk",null);
    add("Xiaomi home screen","com.mi.android.globallauncher","com.miui.home.launcher.Launcher");
    setContentView(box); if(b==null && !getIntent().getBooleanExtra("menu",false)) open("com.termux.x11","com.termux.x11.MainActivity"); }
  protected void onNewIntent(Intent i){ super.onNewIntent(i); if(!i.getBooleanExtra("menu",false)) open("com.termux.x11","com.termux.x11.MainActivity"); }
  public void onBackPressed(){}
  void add(String t,final String p,final String c){ Button b=new Button(this); b.setText(t); b.setTextSize(20); b.setAllCaps(false); b.setOnClickListener(v->open(p,c)); box.addView(b,new LinearLayout.LayoutParams(-1,-2)); }
  void open(String p,String c){ try{ Intent i=c!=null?new Intent().setComponent(new ComponentName(p,c)):getPackageManager().getLaunchIntentForPackage(p);
      startActivity(i.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)); }catch(Exception e){ Toast.makeText(this,"Can't open "+p,Toast.LENGTH_LONG).show(); } }
}
