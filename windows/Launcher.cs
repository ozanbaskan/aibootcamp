using System;
using System.IO;
using System.Diagnostics;
using System.Windows.Forms;
using System.Runtime.InteropServices;

public static class EvrenDesktop5 {
  [STAThread]
  static void Main(){
    try{
      using(var stream=typeof(EvrenDesktop5).Assembly.GetManifestResourceStream("EVREN-Windows.ps1"))
      using(var reader=new StreamReader(stream))
      using(var session=System.Management.Automation.Runspaces.RunspaceFactory.CreateRunspace())
      using(var shell=System.Management.Automation.PowerShell.Create()){
        session.ApartmentState=System.Threading.ApartmentState.STA;
        session.ThreadOptions=System.Management.Automation.Runspaces.PSThreadOptions.UseCurrentThread;
        session.Open();
        shell.Runspace=session;
        shell.AddScript(reader.ReadToEnd()).Invoke();
        if(shell.Streams.Error.Count>0 && shell.InvocationStateInfo.State!=System.Management.Automation.PSInvocationState.Completed)throw new InvalidOperationException();
      }

    }catch{
      MessageBox.Show("Asistan başlatılamadı veya kapandı. Windows ve ChatGPT sürümünü kontrol et. Güvenlik ayarlarını değiştirmeden eğitmenine haber ver.","EVREN",MessageBoxButtons.OK,MessageBoxIcon.Warning);
    }
  }
  [DllImport("winsqlite3.dll",CallingConvention=CallingConvention.Cdecl,ExactSpelling=true, CharSet=CharSet.Unicode)]
  static extern int sqlite3_open16(string path,out IntPtr db);
  [DllImport("winsqlite3.dll",CallingConvention=CallingConvention.Cdecl)]
  static extern int sqlite3_exec(IntPtr db,string sql,IntPtr callback,IntPtr state,IntPtr error);
  [DllImport("winsqlite3.dll",CallingConvention=CallingConvention.Cdecl)]
  static extern int sqlite3_close(IntPtr db);
  static void Exec(IntPtr db,string sql){
    if(sqlite3_exec(db,sql,IntPtr.Zero,IntPtr.Zero,IntPtr.Zero)!=0)throw new InvalidOperationException();
  }
  public static void ProjectMode(string dir){
    string f=Path.Combine(dir,".codex-global-state.sqlite");
    string root=Path.GetFullPath(Path.Combine(Environment.GetEnvironmentVariable("LOCALAPPDATA"),"EVREN-Atolye"));
    if(!String.Equals(Path.GetDirectoryName(Path.GetFullPath(dir)),root,StringComparison.OrdinalIgnoreCase) ||
       !System.Text.RegularExpressions.Regex.IsMatch(Path.GetFileName(dir),"^(Ders|Oturum-[a-f0-9]{32})$") ||
       (File.GetAttributes(dir)&FileAttributes.ReparsePoint)!=0)throw new InvalidOperationException();
    bool fresh=!File.Exists(f);
    if(!fresh && (File.GetAttributes(f)&FileAttributes.ReparsePoint)!=0)throw new InvalidOperationException();
    IntPtr db=IntPtr.Zero;
    try{
      if(sqlite3_open16(f,out db)!=0)throw new InvalidOperationException();
      if(!fresh){
        Exec(db,"PRAGMA wal_checkpoint(TRUNCATE);");
        if(File.Exists(f+"-wal") && new FileInfo(f+"-wal").Length>0)throw new IOException();
        var backup=Path.Combine(dir,"evren-yedek");
        Directory.CreateDirectory(backup);
        if((File.GetAttributes(backup)&FileAttributes.ReparsePoint)!=0)throw new IOException();
        string dest=Path.Combine(backup,"desktop-oncesi.sqlite");
        if(!File.Exists(dest))File.Copy(f,dest);
      }
      Exec(db,"BEGIN IMMEDIATE;");
      if(fresh)Exec(db,"CREATE TABLE settings (scope TEXT NOT NULL,key TEXT NOT NULL,value TEXT NOT NULL,PRIMARY KEY(scope,key)) WITHOUT ROWID; PRAGMA user_version=1;");
      string scope="electron-owner-atoms:signed-out";
      Exec(db,"INSERT OR REPLACE INTO settings(scope,key,value) VALUES('"+scope+"','composer-permission-mode-visibility','true');");
      foreach(var key in new[]{"agent-mode-by-host-id","preferred-non-full-access-agent-mode-by-host-id"}){
        Exec(db,"INSERT OR IGNORE INTO settings(scope,key,value) VALUES('"+scope+"','"+key+"','{}');");
        Exec(db,"UPDATE settings SET value=json_set(value,'$.local','custom') WHERE key='"+key+"' AND scope='"+scope+"' AND json_type(value)='object';");
      }
      Exec(db,"COMMIT;");
    }catch{ if(db!=IntPtr.Zero)sqlite3_exec(db,"ROLLBACK;",IntPtr.Zero,IntPtr.Zero,IntPtr.Zero);throw;}
    finally{if(db!=IntPtr.Zero)sqlite3_close(db);}
  }
}

