param([Parameter(Mandatory)] [string]$Src, [Parameter(Mandatory)] [string]$Dest, [int]$Size = 512, [int]$Threshold = 235)
# Remove o fundo branco (flood fill a partir das bordas, preserva o branco dos olhos/dentes),
# redimensiona e salva como PNG transparente.
Add-Type -AssemblyName System.Drawing
Add-Type -ReferencedAssemblies System.Drawing -TypeDefinition @"
using System; using System.Collections.Generic; using System.Drawing; using System.Drawing.Imaging; using System.Runtime.InteropServices;
public static class BgRemover {
  public static Bitmap Run(Bitmap src, int thr) {
    int w = src.Width, h = src.Height;
    Bitmap bmp = new Bitmap(w, h, PixelFormat.Format32bppArgb);
    using (Graphics g = Graphics.FromImage(bmp)) g.DrawImage(src, 0, 0, w, h);
    var data = bmp.LockBits(new Rectangle(0,0,w,h), ImageLockMode.ReadWrite, PixelFormat.Format32bppArgb);
    byte[] px = new byte[w*h*4]; Marshal.Copy(data.Scan0, px, 0, px.Length);
    bool[] seen = new bool[w*h]; var q = new Queue<int>();
    for (int x=0;x<w;x++){ q.Enqueue(x); q.Enqueue((h-1)*w+x); }
    for (int y=0;y<h;y++){ q.Enqueue(y*w); q.Enqueue(y*w+w-1); }
    while (q.Count>0) {
      int i=q.Dequeue(); if (seen[i]) continue; seen[i]=true;
      int o=i*4; int mn=Math.Min(px[o],Math.Min(px[o+1],px[o+2]));
      if (mn<thr) continue;
      px[o+3]=0;
      int x=i%w, y=i/w;
      if(x>0)q.Enqueue(i-1); if(x<w-1)q.Enqueue(i+1); if(y>0)q.Enqueue(i-w); if(y<h-1)q.Enqueue(i+w);
    }
    Marshal.Copy(px, 0, data.Scan0, px.Length); bmp.UnlockBits(data); return bmp;
  }
}
"@
$img = [System.Drawing.Bitmap]::new($Src)
$clean = [BgRemover]::Run($img, $Threshold)
$out = [System.Drawing.Bitmap]::new($Size, $Size, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
$g = [System.Drawing.Graphics]::FromImage($out)
$g.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
$g.DrawImage($clean, 0, 0, $Size, $Size)
$out.Save($Dest, [System.Drawing.Imaging.ImageFormat]::Png)
$g.Dispose(); $out.Dispose(); $clean.Dispose(); $img.Dispose()
Write-Host "Salvo: $Dest"
