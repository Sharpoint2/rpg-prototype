# Paints the village ground field into res://sprites/tiles/ground_final.png.
# The old image was a tiled 205 px grass motif, which read as visible rows of
# flowers and bright grass in play. This paints one unique 2500 x 1600 field:
# low-frequency colour drift, layered tapered grass blades and scattered
# wildflowers with no repeating cell. Rerun with:
#   powershell -File tools/make_ground.ps1

$code = @'
using System;
using System.Drawing;
using System.Drawing.Drawing2D;
using System.Drawing.Imaging;
using System.IO;

public static class GroundPainter
{
    const int W = 2500;
    const int H = 1600;

    static float Clamp01(float v)
    {
        return v < 0f ? 0f : (v > 1f ? 1f : v);
    }

    static float Lerp(float a, float b, float t)
    {
        return a + (b - a) * t;
    }

    static float Hash(int x, int y, int seed)
    {
        unchecked
        {
            uint h = (uint)(x * 374761393 + y * 668265263 + seed * 144665);
            h = (h ^ (h >> 13)) * 1274126177u;
            h ^= h >> 16;
            return (h & 0xFFFFFF) / 16777215f;
        }
    }

    static float ValueNoise(float x, float y, int seed)
    {
        int x0 = (int)Math.Floor(x);
        int y0 = (int)Math.Floor(y);
        float fx = x - x0;
        float fy = y - y0;
        float sx = fx * fx * (3f - 2f * fx);
        float sy = fy * fy * (3f - 2f * fy);
        float a = Hash(x0, y0, seed);
        float b = Hash(x0 + 1, y0, seed);
        float c = Hash(x0, y0 + 1, seed);
        float d = Hash(x0 + 1, y0 + 1, seed);
        return Lerp(Lerp(a, b, sx), Lerp(c, d, sx), sy);
    }

    static float Fbm(float x, float y, int seed, int octaves)
    {
        float sum = 0f;
        float amp = 0.5f;
        float freq = 1f;
        float norm = 0f;
        for (int i = 0; i < octaves; i++)
        {
            sum += ValueNoise(x * freq, y * freq, seed + i * 101) * amp;
            norm += amp;
            amp *= 0.5f;
            freq *= 2.03f;
        }
        return sum / norm;
    }

    static float Field(float x, float y)
    {
        float wx = x + (Fbm(x / 460f, y / 460f, 91, 2) - 0.5f) * 190f;
        float wy = y + (Fbm(x / 460f, y / 460f, 173, 2) - 0.5f) * 190f;
        float n = Fbm(wx / 290f, wy / 290f, 17, 4);
        return Clamp01(0.5f + (n - 0.5f) * 2.15f);
    }

    static Color Mix(Color a, Color b, float t)
    {
        t = Clamp01(t);
        return Color.FromArgb(
            (int)Lerp(a.R, b.R, t),
            (int)Lerp(a.G, b.G, t),
            (int)Lerp(a.B, b.B, t));
    }

    static Color WithAlpha(Color c, int alpha)
    {
        return Color.FromArgb(Math.Max(0, Math.Min(255, alpha)), c.R, c.G, c.B);
    }

    static void Blade(Graphics g, Random rnd, float x, float y, float angle, float len, float halfW, Color col, int alpha)
    {
        float dx = (float)Math.Cos(angle);
        float dy = (float)Math.Sin(angle);
        float px = -dy;
        float py = dx;
        float bend = (float)(rnd.NextDouble() * 2.0 - 1.0) * len * 0.36f;
        PointF[] pts = new PointF[5];
        float m1 = len * 0.36f;
        float m2 = len * 0.74f;
        float b1 = bend * 0.30f;
        float b2 = bend * 0.72f;
        pts[0] = new PointF(x - px * halfW, y - py * halfW);
        pts[1] = new PointF(x + dx * m1 + px * (b1 - halfW * 0.86f), y + dy * m1 + py * (b1 - halfW * 0.86f));
        pts[2] = new PointF(x + dx * m2 + px * b2, y + dy * m2 + py * b2);
        pts[3] = new PointF(x + dx * len + px * bend, y + dy * len + py * bend);
        pts[4] = new PointF(x + dx * m1 + px * (b1 + halfW * 0.86f), y + dy * m1 + py * (b1 + halfW * 0.86f));
        using (SolidBrush brush = new SolidBrush(WithAlpha(col, alpha)))
        {
            g.FillPolygon(brush, pts);
        }
    }

    static void Flower(Graphics g, Random rnd, float x, float y, float size, Color petal, int petals)
    {
        float baseAngle = (float)(rnd.NextDouble() * Math.PI * 2.0);
        for (int i = 0; i < petals; i++)
        {
            float a = baseAngle + i * (float)(Math.PI * 2.0 / petals);
            float dist = size * 0.62f;
            float cx = x + (float)Math.Cos(a) * dist;
            float cy = y + (float)Math.Sin(a) * dist;
            float rx = size * 0.62f;
            float ry = size * 0.46f;
            GraphicsState st = g.Save();
            g.TranslateTransform(cx, cy);
            g.RotateTransform((float)(a * 180.0 / Math.PI));
            using (SolidBrush b = new SolidBrush(WithAlpha(petal, 205 + rnd.Next(40))))
            {
                g.FillEllipse(b, -rx, -ry, rx * 2f, ry * 2f);
            }
            g.Restore(st);
        }
        float cr = Math.Max(1.1f, size * 0.32f);
        using (SolidBrush c = new SolidBrush(WithAlpha(Color.FromArgb(238, 205, 102), 230)))
        {
            g.FillEllipse(c, x - cr, y - cr, cr * 2f, cr * 2f);
        }
    }

    static Color PickPetal(Random rnd)
    {
        double p = rnd.NextDouble();
        if (p < 0.34) return Color.FromArgb(232, 200, 104);
        if (p < 0.68) return Color.FromArgb(170, 156, 214);
        if (p < 0.88) return Color.FromArgb(238, 238, 222);
        return Color.FromArgb(226, 184, 196);
    }

    public static void Paint(string path, int seed)
    {
        float[] field = new float[W * H];
        Bitmap bmp = new Bitmap(W, H, PixelFormat.Format24bppRgb);
        BitmapData data = bmp.LockBits(new Rectangle(0, 0, W, H), ImageLockMode.WriteOnly, PixelFormat.Format24bppRgb);
        byte[] row = new byte[data.Stride];
        Color low = Color.FromArgb(56, 106, 41);
        Color mid = Color.FromArgb(86, 142, 52);
        Color high = Color.FromArgb(118, 166, 64);
        for (int y = 0; y < H; y++)
        {
            for (int x = 0; x < W; x++)
            {
                float t = Field(x, y);
                field[y * W + x] = t;
                float warm = Fbm(x / 700f, y / 700f, 333, 2) - 0.5f;
                Color baseCol = t < 0.5f ? Mix(low, mid, t * 2f) : Mix(mid, high, (t - 0.5f) * 2f);
                int grain = rndGrain(x, y) - 2;
                int r = Clamp255(baseCol.R + (int)(warm * 26f) + grain);
                int gr = Clamp255(baseCol.G + (int)(warm * 12f) + grain);
                int b = Clamp255(baseCol.B - (int)(warm * 9f) + grain);
                int o = x * 3;
                row[o] = (byte)b;
                row[o + 1] = (byte)gr;
                row[o + 2] = (byte)r;
            }
            System.Runtime.InteropServices.Marshal.Copy(row, 0, data.Scan0 + y * data.Stride, data.Stride);
        }
        bmp.UnlockBits(data);

        Random rnd = new Random(seed);
        using (Graphics g = Graphics.FromImage(bmp))
        {
            g.SmoothingMode = SmoothingMode.AntiAlias;
            g.CompositingQuality = CompositingQuality.HighQuality;
            g.PixelOffsetMode = PixelOffsetMode.HighQuality;

            Color lightA = Color.FromArgb(128, 172, 68);
            Color lightB = Color.FromArgb(176, 202, 92);
            Color deepA = Color.FromArgb(46, 92, 36);
            Color deepB = Color.FromArgb(78, 132, 46);

            for (int i = 0; i < 22000; i++)
            {
                int xi = rnd.Next(W);
                int yi = rnd.Next(H);
                float t = field[yi * W + xi];
                float len = 9f + (float)rnd.NextDouble() * 14f;
                float w = 1.0f + (float)rnd.NextDouble() * 1.2f;
                float ang = (float)(rnd.NextDouble() * Math.PI * 2.0);
                Color col = Mix(deepA, deepB, 0.25f + 0.65f * t * (float)rnd.NextDouble() + 0.1f * (float)rnd.NextDouble());
                Blade(g, rnd, xi, yi, ang, len, w, col, 34 + rnd.Next(44));
            }
            for (int i = 0; i < 36000; i++)
            {
                int xi = rnd.Next(W);
                int yi = rnd.Next(H);
                float t = field[yi * W + xi];
                float len = 6f + (float)rnd.NextDouble() * 11f;
                float w = 0.8f + (float)rnd.NextDouble() * 0.9f;
                float ang = (float)(rnd.NextDouble() * Math.PI * 2.0);
                Color col = Mix(lightA, lightB, 0.15f + 0.7f * t + 0.25f * (float)rnd.NextDouble());
                Blade(g, rnd, xi, yi, ang, len, w, col, 28 + rnd.Next(52));
            }

            for (int i = 0; i < 950; i++)
            {
                float cx = rnd.Next(W);
                float cy = rnd.Next(H);
                float t = field[((int)cy) * W + ((int)cx)];
                int blades = 5 + rnd.Next(5);
                float fanBase = (float)(rnd.NextDouble() * Math.PI * 2.0);
                bool light = rnd.NextDouble() < 0.62;
                Color col = light
                    ? Mix(lightA, lightB, 0.2f + 0.65f * t + 0.2f * (float)rnd.NextDouble())
                    : Mix(deepA, deepB, 0.2f + 0.65f * t + 0.2f * (float)rnd.NextDouble());
                for (int k = 0; k < blades; k++)
                {
                    float ang = fanBase + ((float)rnd.NextDouble() - 0.5f) * 1.1f;
                    float len = 12f + (float)rnd.NextDouble() * 14f;
                    float w = 1.0f + (float)rnd.NextDouble() * 1.1f;
                    float ox = ((float)rnd.NextDouble() - 0.5f) * 7f;
                    Blade(g, rnd, cx + ox, cy, ang, len, w, col, 40 + rnd.Next(48));
                }
            }

            for (int i = 0; i < 9000; i++)
            {
                int xi = rnd.Next(W);
                int yi = rnd.Next(H);
                float t = field[yi * W + xi];
                if (rnd.NextDouble() > 0.35 + t * 0.6) continue;
                float len = 5f + (float)rnd.NextDouble() * 7f;
                float ang = (float)(rnd.NextDouble() * Math.PI * 2.0);
                Color col = Mix(lightB, Color.FromArgb(206, 220, 118), (float)rnd.NextDouble());
                Blade(g, rnd, xi, yi, ang, len, 0.7f + (float)rnd.NextDouble() * 0.6f, col, 46 + rnd.Next(52));
            }

            PointF[] placed = new PointF[320];
            int placedCount = 0;
            for (int attempt = 0; attempt < 9000 && placedCount < placed.Length; attempt++)
            {
                float fx = 24f + (float)rnd.NextDouble() * (W - 48f);
                float fy = 24f + (float)rnd.NextDouble() * (H - 48f);
                bool ok = true;
                for (int j = 0; j < placedCount; j++)
                {
                    float ddx = placed[j].X - fx;
                    float ddy = placed[j].Y - fy;
                    if (ddx * ddx + ddy * ddy < 54f * 54f) { ok = false; break; }
                }
                if (!ok) continue;
                placed[placedCount++] = new PointF(fx, fy);
                float size = 2.6f + (float)rnd.NextDouble() * 1.9f;
                int petals = 4 + rnd.Next(3);
                Flower(g, rnd, fx, fy, size, PickPetal(rnd), petals);
            }
            for (int i = 0; i < 620; i++)
            {
                float fx = 16f + (float)rnd.NextDouble() * (W - 32f);
                float fy = 16f + (float)rnd.NextDouble() * (H - 32f);
                float size = 1.4f + (float)rnd.NextDouble() * 0.9f;
                Flower(g, rnd, fx, fy, size, PickPetal(rnd), 3 + rnd.Next(2));
            }
        }

        bmp.Save(path, ImageFormat.Png);
        bmp.Dispose();
    }

    static int rndGrain(int x, int y)
    {
        return (int)(Hash(x, y, 777) * 5f);
    }

    static int Clamp255(int v)
    {
        return v < 0 ? 0 : (v > 255 ? 255 : v);
    }
}
'@

Add-Type -TypeDefinition $code -ReferencedAssemblies System.Drawing

$root = Split-Path -Parent $PSScriptRoot
$out = Join-Path $root 'sprites\tiles\ground_final.png'
[GroundPainter]::Paint($out, 20261226)
Write-Host ('Wrote ' + $out)
