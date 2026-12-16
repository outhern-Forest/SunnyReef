using System;
using System.Runtime.InteropServices;
using System.Text;
using System.Threading;

// For an isolated Windows runner with an interactive desktop and a fresh profile.
public static class WindowTest {
    // 360 x 240, 24-bit BMP with no row padding. Ignore the file header.
    public static double[] Difference(byte[] a,byte[] b) {
        int n=360*240*3;
        if(a.Length!=b.Length || a.Length<n) throw new Exception("Unexpected bitmap");
        int sum=0, peak=0, large=0;
        for(int i=a.Length-n;i<a.Length;i++) {
            int diff=Math.Abs(a[i]-b[i]);
            sum+=diff; peak=Math.Max(peak,diff); if(diff>8) large++;
        }
        return new double[]{(double)sum/n,peak,(double)large/n};
    }
    [StructLayout(LayoutKind.Sequential)] public struct Point { public int x,y; }
    [StructLayout(LayoutKind.Sequential)] public struct Rect { public int l,t,r,b; }
    public delegate bool Visit(IntPtr w, IntPtr state);
    [DllImport("user32")] static extern bool EnumWindows(Visit cb,IntPtr state);
    [DllImport("user32")] static extern bool EnumChildWindows(IntPtr parent,Visit cb,IntPtr state);
    [DllImport("user32")] static extern uint GetWindowThreadProcessId(IntPtr w,out int pid);
    [DllImport("user32", CharSet=CharSet.Unicode)] static extern int GetClassName(IntPtr w,StringBuilder cls,int n);
    [DllImport("user32", CharSet=CharSet.Unicode)] static extern int GetWindowText(IntPtr w,StringBuilder txt,int n);
    [DllImport("user32")] public static extern bool IsWindowVisible(IntPtr w);
    [DllImport("user32")] public static extern bool IsWindow(IntPtr w);
    [DllImport("user32")] public static extern IntPtr GetParent(IntPtr w);
    [DllImport("user32")] public static extern uint GetDpiForSystem();
    [DllImport("user32")] static extern bool GetClientRect(IntPtr w,out Rect r);
    [DllImport("user32")] static extern bool ClientToScreen(IntPtr w,ref Point p);
    [DllImport("user32")] static extern bool SetCursorPos(int x,int y);
    [DllImport("user32")] static extern IntPtr WindowFromPoint(Point p);
    [DllImport("user32")] static extern IntPtr GetAncestor(IntPtr w,uint level);
    [DllImport("user32")] static extern bool ShowWindowAsync(IntPtr w,int cmd);
    [DllImport("user32")] static extern bool SetWindowPos(IntPtr w,IntPtr order,int x,int y,int width,int height,uint flags);
    [DllImport("user32")] static extern bool GetWindowRect(IntPtr w,out Rect rect);
    static IntPtr dialog;
    static Rect placement;
    public static void RestoreDialog() {
        if (dialog!=IntPtr.Zero && IsWindow(dialog) && Class(dialog)=="#32770")
            SetWindowPos(dialog,IntPtr.Zero,placement.l,placement.t,0,0,0x15);
    }
    public static string Obstruction(int x,int y,bool minimize) {
        var w=GetAncestor(WindowFromPoint(new Point{x=x,y=y}),2);
        var name=System.Diagnostics.Process.GetProcessById(Owner(w)).ProcessName;
        var cls=Class(w);
        if (minimize && (cls=="ConsoleWindowClass" || cls=="CASCADIA_HOSTING_WINDOW_CLASS"))
            ShowWindowAsync(w,6);
        // The hosted image sometimes has a Performance Options dialog open.
        // Move it out of the test area without answering it or changing any setting.
        if (minimize && cls=="#32770" && name=="SystemPropertiesPerformance" && dialog==IntPtr.Zero && GetWindowRect(w,out placement)) {
            dialog=w;
            SetWindowPos(dialog,IntPtr.Zero,x*2-36,y*2-26,0,0,0x15);
        }
        return cls+" / "+name;
    }
    [DllImport("user32")] static extern void mouse_event(uint flags,uint x,uint y,uint data,UIntPtr extra);
    [DllImport("user32")] static extern bool PostMessageW(IntPtr w,uint msg,IntPtr a,IntPtr b);
    public static int Owner(IntPtr w) {int pid; GetWindowThreadProcessId(w,out pid); return pid;}
    public static string Class(IntPtr w) {var sb=new StringBuilder(256); GetClassName(w,sb,sb.Capacity);return sb.ToString();}
    public static string Title(IntPtr w) {var sb=new StringBuilder(256); GetWindowText(w,sb,sb.Capacity);return sb.ToString();}
    public static IntPtr Find(int pid,string cls) {
        IntPtr target=IntPtr.Zero;
        Visit look=(w,z)=>{
            if (Owner(w)!=pid || Class(w)!=cls) return true;
            target=w; return false;
        };
        EnumWindows((w,z)=>{
            if (!look(w,z)) return false;
            if (cls=="SunnyReefBackground" && (Class(w)=="WorkerW" || Class(w)=="Progman"))
                EnumChildWindows(w,look,z);
            return target==IntPtr.Zero;
        },IntPtr.Zero);
        return target;
    }
    public static int[] Box(IntPtr w) {
        Point p=new Point(); Rect r;
        if (!GetClientRect(w,out r) || !ClientToScreen(w,ref p)) throw new Exception("No client area");
        return new int[]{p.x,p.y,r.r,r.b};
    }
    public static string Hover(int x,int y) {
        if (!SetCursorPos(x,y)) throw new Exception("Cannot move the cursor");
        Thread.Sleep(450);
        return Class(WindowFromPoint(new Point{x=x,y=y}));
    }
    public static void Click(int x,int y,bool twice,bool onDesktop) {
        var target=Hover(x,y);
        if (onDesktop ? (target!="SysListView32" && target!="SHELLDLL_DefView" && target!="Progman" && target!="WorkerW" && target!="SunnyReefBackground") : target!="SunnyReefWindow.v1.0")
            throw new Exception("Unexpected click target "+target+" at "+x+","+y);
        for(int i=0;i<(twice?2:1);++i){
            mouse_event(2,0,0,0,UIntPtr.Zero);
            Thread.Sleep(85);
            mouse_event(4,0,0,0,UIntPtr.Zero);
            Thread.Sleep(100);
        }
        Thread.Sleep(850);
    }
    public static bool Quit(IntPtr w,int pid) {
        return Owner(w)==pid && Class(w)=="SunnyReefWindow.v1.0" &&
            PostMessageW(w,0x8010,IntPtr.Zero,IntPtr.Zero);
    }
}
