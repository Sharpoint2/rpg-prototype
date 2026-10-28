# Generates the four bespoke one-shots under res://audio/.
# Pure synthesis, no external samples: rerun with `powershell -File tools/make_sfx.ps1`.

$code = @'
using System;
using System.IO;

public static class SfxGen
{
    const int SR = 44100;
    static readonly Random Rng = new Random(7);

    public static void Write(string path, float[] data)
    {
        float peak = 0f;
        for (int i = 0; i < data.Length; i++) peak = Math.Max(peak, Math.Abs(data[i]));
        float gain = peak > 0f ? 0.86f / peak : 1f;

        using (var fs = new FileStream(path, FileMode.Create))
        using (var bw = new BinaryWriter(fs))
        {
            int bytes = data.Length * 2;
            bw.Write(System.Text.Encoding.ASCII.GetBytes("RIFF"));
            bw.Write(36 + bytes);
            bw.Write(System.Text.Encoding.ASCII.GetBytes("WAVEfmt "));
            bw.Write(16);
            bw.Write((short)1);
            bw.Write((short)1);
            bw.Write(SR);
            bw.Write(SR * 2);
            bw.Write((short)2);
            bw.Write((short)16);
            bw.Write(System.Text.Encoding.ASCII.GetBytes("data"));
            bw.Write(bytes);
            for (int i = 0; i < data.Length; i++)
            {
                float v = data[i] * gain;
                v = Math.Max(-0.98f, Math.Min(0.98f, v));
                bw.Write((short)(v * 32000f));
            }
        }
    }

    static float Noise()
    {
        return (float)(Rng.NextDouble() * 2.0 - 1.0);
    }

    static float Sine(float phase)
    {
        return (float)Math.Sin(phase * Math.PI * 2.0);
    }

    static float Triangle(float phase)
    {
        float p = phase - (float)Math.Floor(phase);
        return 4f * Math.Abs(p - 0.5f) - 1f;
    }

    static void Reverb(float[] buffer, float delaySeconds, float feedback)
    {
        int delay = (int)(delaySeconds * SR);
        for (int i = delay; i < buffer.Length; i++)
            buffer[i] += buffer[i - delay] * feedback;
    }

    public static void Footstep(string path)
    {
        int n = (int)(0.22f * SR);
        var d = new float[n];
        float lp = 0f;
        for (int i = 0; i < n; i++)
        {
            float t = i / (float)SR;
            float attack = Math.Min(1f, t / 0.004f);
            float env = attack * (float)Math.Exp(-t / 0.055);
            lp += 0.16f * (Noise() - lp);
            float thump = Sine(88f * t) * (float)Math.Exp(-t / 0.035);
            d[i] = (lp * 2.2f + thump * 0.7f) * env;
        }
        Write(path, d);
    }

    public static void MoonSlash(string path)
    {
        int n = (int)(0.6f * SR);
        var d = new float[n];
        float low = 0f;
        float low2 = 0f;
        for (int i = 0; i < n; i++)
        {
            float t = i / (float)SR;
            float swell = (float)Math.Exp(-Math.Pow((t - 0.13) / 0.13, 2.0));
            float fc = 700f + 5200f * swell;
            float a = 1f - (float)Math.Exp(-2.0 * Math.PI * fc / SR);
            low += a * (Noise() - low);
            low2 += a * 0.35f * (Noise() - low2);
            float band = low - low2;
            float env = Math.Min(1f, t / 0.012f) * (float)Math.Exp(-t / 0.19);
            float shingPhase = 2600f * t - 500f * t * t;
            float shing = Sine(shingPhase) * (float)Math.Exp(-t / 0.045) * 0.35f;
            float air = Noise() * (float)Math.Exp(-t / 0.09) * 0.06f;
            d[i] = band * 3.4f * env + shing + air;
        }
        Write(path, d);
    }

    static void Note(float[] d, float startSec, float freq, float lengthSec, float amp)
    {
        int start = (int)(startSec * SR);
        int count = (int)(lengthSec * SR);
        for (int i = 0; i < count && start + i < d.Length; i++)
        {
            float t = i / (float)SR;
            float env = Math.Min(1f, t / 0.01f) * (float)Math.Exp(-t / (lengthSec * 0.32f));
            float body = Triangle(freq * t) + 0.22f * Sine(freq * 2f * t);
            d[start + i] += body * env * amp;
        }
    }

    public static void Victory(string path)
    {
        int n = (int)(1.7f * SR);
        var d = new float[n];
        Note(d, 0.00f, 523.25f, 0.55f, 0.55f);
        Note(d, 0.11f, 659.25f, 0.55f, 0.55f);
        Note(d, 0.22f, 783.99f, 0.60f, 0.55f);
        Note(d, 0.34f, 1046.50f, 1.30f, 0.60f);
        Note(d, 0.34f, 523.25f, 1.20f, 0.20f);
        Reverb(d, 0.11f, 0.26f);
        Write(path, d);
    }

    public static void Defeat(string path)
    {
        int n = (int)(2.0f * SR);
        var d = new float[n];
        float low = 0f;
        for (int i = 0; i < n; i++)
        {
            float t = i / (float)SR;
            float drone = Sine(110f * t) * (float)Math.Exp(-t / 0.7f) * 0.18f;
            low += 0.05f * (drone - low);
            d[i] += low;
        }
        Note(d, 0.00f, 392.00f, 0.70f, 0.45f);
        Note(d, 0.18f, 329.63f, 0.75f, 0.45f);
        Note(d, 0.36f, 261.63f, 0.85f, 0.45f);
        Note(d, 0.54f, 220.00f, 1.40f, 0.50f);
        Reverb(d, 0.13f, 0.24f);
        Write(path, d);
    }
}
'@

Add-Type -TypeDefinition $code -Language CSharp

$root = Split-Path -Parent $PSScriptRoot
$audio = Join-Path $root "audio"
New-Item -ItemType Directory -Force -Path $audio | Out-Null

[SfxGen]::MoonSlash((Join-Path $audio "moon_slash.wav"))
[SfxGen]::Victory((Join-Path $audio "victory.wav"))
[SfxGen]::Defeat((Join-Path $audio "defeat.wav"))
[SfxGen]::Footstep((Join-Path $audio "footstep_grass.wav"))

Get-ChildItem $audio -Filter *.wav | Select-Object Name, Length
