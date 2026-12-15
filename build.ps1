param([string]$Out)
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Drawing
Add-Type -ReferencedAssemblies System.Drawing -TypeDefinition @'
using System; using System.Collections.Generic; using System.Drawing; using System.Drawing.Imaging; using System.IO; using System.Runtime.InteropServices;
public class Cv {
  public int W,H; public const int S=4; public double[] P; // premultiplied rgba at S x
  public Cv(int w,int h){W=w*S;H=h*S;P=new double[W*H*4];}
  public void Blend(int x,int y,double r,double g,double b,double a){ if(a<=0)return; int i=(y*W+x)*4; double k=1-a;
    P[i]=P[i]*k+r*a;P[i+1]=P[i+1]*k+g*a;P[i+2]=P[i+2]*k+b*a;P[i+3]=P[i+3]*k+a; }
  static double Cl(double v){return v<0?0:v>1?1:v;}
  // rounded rect in gui pixels; border 0.5 gui px drawn inside
  public void RR(double x0,double y0,double x1,double y1,double r,int fill,int line){
    double cx=(x0+x1)/2*S,cy=(y0+y1)/2*S,hx=(x1-x0)/2*S,hy=(y1-y0)/2*S,rr=Math.Min(r*S,Math.Min(hx,hy));
    for(int y=Math.Max(0,(int)(y0*S)-1);y<Math.Min(H,(int)(y1*S)+2);y++) for(int x=Math.Max(0,(int)(x0*S)-1);x<Math.Min(W,(int)(x1*S)+2);x++){
      double qx=Math.Abs(x+.5-cx)-hx+rr,qy=Math.Abs(y+.5-cy)-hy+rr;
      double d=Math.Sqrt(Math.Pow(Math.Max(qx,0),2)+Math.Pow(Math.Max(qy,0),2))+Math.Min(Math.Max(qx,qy),0)-rr;
      double o=Cl(.5-d),inn=Cl(.5-(d+2)); Px(x,y,fill,inn); Px(x,y,line,o-inn); Px(x,y,fill,0);
    }}
  void Px(int x,int y,int c,double k){ uint u=(uint)c; Blend(x,y,((u>>16)&255)/255.0,((u>>8)&255)/255.0,(u&255)/255.0,((u>>24)&255)/255.0*k); }
  public void Block(int gx,int gy,int c){ for(int y=0;y<S;y++)for(int x=0;x<S;x++)Px(gx*S+x,gy*S+y,c,1); }
  public void Save(string f){ Directory.CreateDirectory(Path.GetDirectoryName(f)); int[] d=new int[W*H];
    for(int i=0;i<d.Length;i++){ double a=P[i*4+3]; if(a<=0)continue; Func<double,int> q=v=>(int)Math.Round(Cl(v/a)*255); d[i]=((int)Math.Round(Cl(a)*255)<<24)|(q(P[i*4])<<16)|(q(P[i*4+1])<<8)|q(P[i*4+2]); }
    using(Bitmap b=new Bitmap(W,H,PixelFormat.Format32bppArgb)){ BitmapData l=b.LockBits(new Rectangle(0,0,W,H),ImageLockMode.WriteOnly,b.PixelFormat); Marshal.Copy(d,0,l.Scan0,d.Length); b.UnlockBits(l); b.Save(f,ImageFormat.Png);} }
}
public static class Glass {
  const int PANEL=unchecked((int)0xC414161C), PLINE=unchecked((int)0x66FFFFFF), SLOT=unchecked((int)0x17FFFFFF), SLINE=unchecked((int)0x38FFFFFF),
            DARK=unchecked((int)0x70000000), GLYPH=unchecked((int)0x8CFFFFFF);
  static int[] Load(string f,out int w,out int h){ using(Bitmap s=new Bitmap(f)){ w=s.Width;h=s.Height; int[] d=new int[w*h]; for(int y=0;y<h;y++)for(int x=0;x<w;x++)d[y*w+x]=s.GetPixel(x,y).ToArgb(); return d; } }
  class Comp{public int x0=9999,y0=9999,x1=-1,y1=-1;public List<int> px=new List<int>();public int BW{get{return x1-x0+1;}}public int BH{get{return y1-y0+1;}}public double Fill{get{return px.Count/(double)(BW*BH);}}}
  static List<Comp> Comps(bool[] m,int w,int h){ List<Comp> r=new List<Comp>(); bool[] v=new bool[m.Length]; Stack<int> st=new Stack<int>();
    for(int i=0;i<m.Length;i++){ if(!m[i]||v[i])continue; Comp c=new Comp(); v[i]=true; st.Push(i);
      while(st.Count>0){int p=st.Pop();int x=p%w,y=p/w;c.px.Add(p);c.x0=Math.Min(c.x0,x);c.x1=Math.Max(c.x1,x);c.y0=Math.Min(c.y0,y);c.y1=Math.Max(c.y1,y);
        if(x>0&&m[p-1]&&!v[p-1]){v[p-1]=true;st.Push(p-1);} if(x<w-1&&m[p+1]&&!v[p+1]){v[p+1]=true;st.Push(p+1);} if(y>0&&m[p-w]&&!v[p-w]){v[p-w]=true;st.Push(p-w);} if(y<h-1&&m[p+w]&&!v[p+w]){v[p+w]=true;st.Push(p+w);} }
      r.Add(c);} return r; }
  static bool[] Mask(int[] d,Func<int,bool> f){ bool[] m=new bool[d.Length]; for(int i=0;i<d.Length;i++)m[i]=f(d[i]); return m; }
  static int Sat(int v){ int r=(v>>16)&255,g=(v>>8)&255,b=v&255; return Math.Max(r,Math.Max(g,b))-Math.Min(r,Math.Min(g,b)); }
  static int A(int c){return (int)((uint)c>>24);}
  public static string Container(string src,string dst){ int w,h; int[] d=Load(src,out w,out h); Cv c=new Cv(w,h); int slots=0,glyph=0,kept=0;
    foreach(Comp p in Comps(Mask(d,v=>A(v)>0),w,h)) if(p.BW>20&&p.BH>12) c.RR(p.x0,p.y0,p.x1+1,p.y1+1,6,PANEL,PLINE);
    bool[] used=new bool[d.Length];
    foreach(Comp p in Comps(Mask(d,v=>A(v)>0&&(v&0xFFFFFF)==0x000000),w,h)) if(p.BW>=14&&p.BH>=10&&p.Fill>.6){ c.RR(p.x0-1,p.y0-1,p.x1+2,p.y1+2,3,DARK,SLINE); Use(used,p,w); }
    foreach(Comp p in Comps(Mask(d,v=>A(v)>0&&(v&0xFFFFFF)==0x8B8B8B),w,h)){
      if(used[p.px[0]])continue;
      if((p.BW>=10&&p.BH>=10||p.BW>=5&&p.BH>=40)&&p.Fill>.7){ c.RR(p.x0-.5,p.y0-.5,p.x1+1.5,p.y1+1.5,3,SLOT,SLINE); Use(used,p,w); slots++; }
      else if(p.px.Count>=6){ HashSet<int> set=new HashSet<int>(p.px); foreach(int q in p.px){ bool ok=q%w+16<=w; for(int yy=0;yy<16&&ok;yy++)for(int xx=0;xx<16&&ok;xx++) ok=set.Contains(q+yy*w+xx); if(!ok)continue; int sx=q%w,sy=q/w; c.RR(sx-.5,sy-.5,sx+16.5,sy+16.5,3,SLOT,SLINE); slots++; for(int yy=0;yy<16;yy++)for(int xx=0;xx<16;xx++){set.Remove(q+yy*w+xx);used[q+yy*w+xx]=true;} } foreach(int i in set) c.Block(i%w,i/w,GLYPH); glyph++; } }
    string nm=Path.GetFileNameWithoutExtension(src); bool noIcons=nm=="anvil"||nm=="smithing"||nm=="recipe_book"||nm=="enchanting_table";
    foreach(Comp p in Comps(Mask(d,v=>A(v)>0&&Sat(v)>10),w,h)) if(p.BW>=18&&p.BH>=30&&p.Fill>.8){ c.RR(p.x0,p.y0,p.x1+1,p.y1+1,3,DARK,SLINE); Use(used,p,w); }
    for(int i=0;i<d.Length&&!noIcons;i++){ int v=d[i]; if(A(v)==0||used[i])continue; int r=(v>>16)&255,g=(v>>8)&255,b=v&255; if(Math.Max(r,Math.Max(g,b))-Math.Min(r,Math.Min(g,b))>10){ c.Block(i%w,i/w,v); kept++; } }
    c.Save(dst); return Path.GetFileName(src)+": slots "+slots+", glyphs "+glyph+", coloured px "+kept; }
  static void Use(bool[] u,Comp p,int w){ for(int y=p.y0;y<=p.y1;y++)for(int x=p.x0;x<=p.x1;x++)u[y*w+x]=true; }
  // pixels equal in the normal and highlighted sprite are the icon; the rest is button background
  public static void IconBox(string a,string b,string dst,int fill,int line){ int w,h; int[] p=Load(a,out w,out h),q=Load(b,out w,out h); Cv c=new Cv(w,h); c.RR(0,0,w,h,4,fill,line); for(int i=0;i<p.Length;i++) if(p[i]==q[i]&&A(p[i])>0&&!((p[i]&0xFFFFFF)==0xFFFFFF&&(i%w<2||i/w<2||i%w>=w-2||i/w>=h-2))) c.Block(i%w,i/w,p[i]); c.Save(dst); }
  public static void Tint(string a,string dst,int col){ int w,h; int[] p=Load(a,out w,out h); Cv c=new Cv(w,h); for(int i=0;i<p.Length;i++) if(A(p[i])>0) c.Block(i%w,i/w,col); c.Save(dst); }
  public static void Box(string dst,int w,int h,double x0,double y0,double x1,double y1,double r,int fill,int line){ Cv c=new Cv(w,h); c.RR(x0,y0,x1,y1,r,fill,line); c.Save(dst); }
}
'@
function C([string]$h) { [BitConverter]::ToInt32([BitConverter]::GetBytes([Convert]::ToUInt32($h, 16)), 0) }
$hud = "$Out\assets\minecraft\textures\gui\sprites\hud"; $enc = New-Object Text.UTF8Encoding($false)
$panel = C 'C414161C'; $pline = C '66FFFFFF'; $slot = C '17FFFFFF'; $line = C '30FFFFFF'; $blue = C '8C2B4BFF'; $bline = C 'FFB9C6FF'
# Hotbar: items sit at x = 3 + 20i, y = 3 (16px)
$c = New-Object Cv 182, 22
$c.RR(0, 0, 182, 22, 5, $panel, $pline)
foreach ($i in 0..8) { $c.RR(2 + 20 * $i, 2, 20 + 20 * $i, 20, 3, $slot, $line) }
$c.Save("$hud\hotbar.png")
# Selection sprite is drawn one pixel up and left of the hotbar
[Glass]::Box("$hud\hotbar_selection.png", 24, 23, 2, 2, 22, 22, 4, $blue, $bline)
foreach ($s in @(@('left', 0), @('right', 7))) {
  $c = New-Object Cv 29, 24; $x = $s[1]
  $c.RR($x, 1, $x + 22, 23, 5, $panel, $pline); $c.RR($x + 2, 3, $x + 20, 21, 3, $slot, $line)
  $c.Save("$hud\hotbar_offhand_$($s[0]).png")
}
function Bar($name, $fill, $edge) { [Glass]::Box("$hud\$name.png", 182, 5, 0, 0.5, 182, 4.5, 2, $fill, $edge) }
Bar 'experience_bar_background' $panel $line
Bar 'experience_bar_progress' (C 'FF4BD97B') (C 'FFA6F5BF')
Bar 'jump_bar_background' $panel $line
Bar 'jump_bar_progress' (C 'FF3F5CFF') $bline
Bar 'jump_bar_cooldown' (C 'FFD9534B') (C 'FFF5AAA6')
[Glass]::Box("$hud\locator_bar_background.png", 12, 5, 0, 0.5, 12, 4.5, 2, $panel, $line)
[IO.File]::WriteAllText("$hud\locator_bar_background.png.mcmeta", '{"gui":{"scaling":{"type":"nine_slice","width":12,"height":5,"border":{"left":5,"right":5,"top":1,"bottom":1}}}}', $enc)
[IO.File]::WriteAllText("$Out\pack.mcmeta", '{"pack":{"description":"Dark glass hotbar, XP bar, hearts, food and armor","min_format":75,"max_format":75}}', $enc)