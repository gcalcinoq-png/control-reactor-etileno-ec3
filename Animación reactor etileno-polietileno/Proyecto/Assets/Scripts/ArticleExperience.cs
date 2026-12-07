using System;
using System.Collections;
using System.Globalization;
using System.IO;
using UnityEngine;

namespace ReactorArticulo
{
    public sealed partial class ArticleExperience : MonoBehaviour
    {
        static readonly Color Ink = new Color32(238, 246, 253, 255);
        static readonly Color Muted = new Color32(163, 184, 204, 255);
        static readonly Color Card = new Color32(22, 37, 54, 255);
        static readonly Color Grid = new Color32(47, 67, 87, 255);
        static readonly Color Accent = new Color32(101, 232, 198, 255);
        static readonly Color Hot = new Color32(255, 105, 94, 255);
        static readonly Color Cold = new Color32(91, 174, 255, 255);
        static readonly Color Solids = new Color32(255, 205, 103, 255);
        static readonly Color[] Series = { new Color32(106, 181, 255, 255),
            new Color32(255, 172, 101, 255), new Color32(99, 230, 178, 255), Ink };
        static readonly string[] Tabs = { "Reactor", "Refrigerante", "Etileno", "Perturbaciones", "Error" };
        static readonly string[] ChartTitles = { "Temperatura del reactor", "Temperatura del agua de entrada",
            "Concentración de etileno en el reactor", "Perturbaciones respecto al nominal",
            "Error de temperatura frente a la consigna" };
        static readonly string[] Units = { "K", "K", "mol/m³", "%", "K" };
        static readonly float[] Events = { 2, 5, 6, 8, 10, 13, 14, 16 };
        static readonly Rect Plot = new Rect(861, 283, 672, 267);
        const int PlotW = 672, PlotH = 267;

        ArticleTrace trace;
        GUIStyle label;
        Texture2D disc;
        Texture2D[] chart;
        float low, high, tick;
        float hour, phase, speed = 1;
        int selected = 2, view;
        bool paused, closeScale, capturing;
        string captureFolder;
        int captureFrames = 1;
        float captureHour = 7;
        string Number(float v, string format = "F2") => v.ToString(format, CultureInfo.GetCultureInfo("es-PE"));

        void Awake()
        {
            Application.targetFrameRate = 60;
            trace = new ArticleTrace();
            disc = new Texture2D(32, 32, TextureFormat.RGBA32, false);
            var pixels = new Color[32 * 32];
            for (int y = 0; y < 32; y++)
                for (int x = 0; x < 32; x++)
                    pixels[y * 32 + x] = new Color(1, 1, 1,
                        Mathf.Clamp01(16 - Vector2.Distance(new Vector2(x, y), new Vector2(15.5f, 15.5f))));
            disc.SetPixels(pixels);
            disc.Apply();
            var args = Environment.GetCommandLineArgs();
            if (Array.IndexOf(args, "--present") >= 0) { paused = true; hour = 6.15f; }
            closeScale = Array.IndexOf(args, "--zoom") >= 0;
            for (int i = 0; i < args.Length - 1; i++)
            {
                switch (args[i])
                {
                    case "--capture": captureFolder = args[++i]; capturing = true; break;
                    case "--hour": captureHour = float.Parse(args[++i], CultureInfo.InvariantCulture); break;
                    case "--frames": captureFrames = int.Parse(args[++i], CultureInfo.InvariantCulture); break;
                    case "--view": view = Mathf.Clamp(int.Parse(args[++i]), 0, 4); break;
                }
            }
            if (capturing) { paused = true; hour = captureHour; }
            BuildChart();
            Debug.Log($"RXA_READY | {trace.Count} muestras | MAE {string.Join(", ", trace.Mae)}");
        }

        void Start()
        {
            if (capturing) StartCoroutine(Capture());
        }

        void Update()
        {
            if (capturing) return;
            if (Input.GetKeyDown(KeyCode.Space)) paused = !paused;
            if (Input.GetKeyDown(KeyCode.Alpha1)) selected = 0;
            if (Input.GetKeyDown(KeyCode.Alpha2)) selected = 1;
            if (Input.GetKeyDown(KeyCode.Alpha3)) selected = 2;
            if (Input.GetKeyDown(KeyCode.Escape)) Application.Quit();
            if (paused) return;
            phase += Time.unscaledDeltaTime;
            hour = Mathf.Min(ArticleTrace.Hours, hour + Time.unscaledDeltaTime * .30f * speed);
            if (hour >= ArticleTrace.Hours) paused = true;
        }

        void OnGUI()
        {
            if (trace == null) return;
            float scale = Mathf.Min(Screen.width / 1600f, Screen.height / 900f);
            GUI.matrix = Matrix4x4.TRS(new Vector3((Screen.width - 1600 * scale) / 2,
                (Screen.height - 900 * scale) / 2, 0), Quaternion.identity, new Vector3(scale, scale, 1));
            if (label == null) label = new GUIStyle(GUI.skin.label) { richText = false };
            Fill(new Rect(0, 0, 1600, 900), new Color32(12, 22, 34, 255));
            Fill(new Rect(32, 26, 4, 52), Accent);
            Text(48, 18, 1000, 20, "POLIMERIZACIÓN DE ETILENO   /   REACTOR DE LECHO FLUIDIZADO", 14, Accent, true);
            Text(48, 41, 1000, 48, "Cómo se regula la temperatura del reactor", 34, Ink, true);
            Text(1133, 29, 435, 22, "SIMULINK · 18 h SIMULADAS · REPRODUCCIÓN ACELERADA", 13, Accent, true);
            Text(1133, 56, 435, 22, "Montaje esquemático inspirado en la Figura 1", 14, Muted);
            Fill(new Rect(32, 105, 750, 669), Card, 12);
            Fill(new Rect(802, 105, 766, 669), Card, 12);
            Text(54, 122, 530, 30, "Recorrido del gas y del agua", 24, Ink, true);
            Text(54, 155, 710, 22, "Etileno + catalizador → polietileno. El gas vuelve al reactor tras enfriarse.", 15, Muted);
            DrawSchematic();
            DrawResults();
            DrawTimeline();
        }

        void DrawResults()
        {
            Text(824, 123, 690, 33, "Curvas calculadas en Simulink", 24, Ink, true);
            Text(824, 157, 705, 20, "El controlador seleccionado gobierna los valores que ves en el esquema.", 14, Muted);
            for (int j = 0; j < Tabs.Length; j++)
                if (Button(new Rect(824 + 145 * j, 194, 134, 35), Tabs[j], view == j))
                { view = j; BuildChart(); }
            Text(824, 244, 525, 27, ChartTitles[view] + "  ·  " + Units[view], 17, Ink, true);
            if (view == 4 && Button(new Rect(1356, 239, 179, 31),
                closeScale ? "Ver escala completa" : "Ampliar a ±0,75 K", closeScale))
            { closeScale = !closeScale; BuildChart(); }
            if (view == 4 && closeScale) Text(824, 264, 680, 18, "Escala ampliada. Los picos fuera de la banda quedan recortados.", 11, Muted);

            Fill(Plot, new Color32(13, 26, 40, 255), 3);
            for (float v = Mathf.Ceil(low / tick) * tick; v <= high + .0001f; v += tick)
            {
                float y = Plot.yMax - Mathf.InverseLerp(low, high, v) * Plot.height;
                Fill(new Rect(Plot.x, y, Plot.width, 1), Grid);
                Text(821, y - 9, 38, 20, Number(v, tick < 1 ? "F2" : "F0"), 11, Muted);
            }
            for (int h = 0; h <= 18; h += 3)
            {
                float x = Plot.x + Plot.width * h / ArticleTrace.Hours;
                Fill(new Rect(x, Plot.y, 1, Plot.height), Grid);
                Text(x - 8, Plot.yMax + 6, 38, 20, h.ToString(), 12, Muted);
            }
            float fraction = hour / ArticleTrace.Hours;
            float cursor = Plot.x + Plot.width * fraction;
            if (fraction > 0)
            {
                GUI.BeginGroup(new Rect(Plot.x, Plot.y, Plot.width * fraction, Plot.height));
                for (int j = 0; j < chart.Length; j++)
                    if (j != selected || view == 3) GUI.DrawTexture(new Rect(0, 0, PlotW, PlotH), chart[j]);
                if (view != 3) GUI.DrawTexture(new Rect(0, 0, PlotW, PlotH), chart[selected]);
                GUI.EndGroup();
            }
            Fill(new Rect(cursor, Plot.y, 1, Plot.height), Accent);
            int activeSeries = view == 3 ? 0 : selected;
            float value = CurrentPlotValue(activeSeries);
            if (value >= low && value <= high)
                Dot(new Vector2(cursor, Plot.yMax - Mathf.InverseLerp(low, high, value) * Plot.height),
                    10, view == 3 ? Solids : Series[selected]);
            Text(1421, 573, 113, 22, "Tiempo (h)", 12, Muted);
            if (view == 3)
            {
                Key(829, 600, Solids, "Actividad del catalizador");
                Key(1050, 600, Cold, "Concentración de alimentación");
            }
            else if (view == 0) Key(829, 600, Ink, "Consigna escalonada");
            else Key(829, 600, Series[selected], "Cursor del controlador seleccionado");

            Text(824, 632, 704, 19, "RESULTADO DEL ENSAYO COMPLETO   /   CLIC PARA MOSTRAR EL CONTROLADOR EN EL ESQUEMA", 11, Muted, true);
            for (int j = 0; j < 3; j++)
            {
                float x = 824 + j * 242;
                var area = new Rect(x, 658, 228, 95);
                Fill(area, j == selected ? new Color32(28, 66, 73, 255) : new Color32(16, 30, 45, 255), 7);
                if (GUI.Button(area, GUIContent.none, GUIStyle.none)) selected = j;
                Text(x + 13, 668, 200, 23, ArticleTrace.Controllers[j], 16, Series[j], true);
                Text(x + 13, 692, 200, 26, "MAE   " + Number((float)trace.Mae[j], "F3") + " K", 20, Ink, true);
                Text(x + 13, 724, 200, 20, "Error máximo   " + Number(trace.MaxError[j], "F3") + " K", 13, Muted);
            }
        }

        float CurrentPlotValue(int series)
        {
            if (view == 0) return trace.At(hour, 2 + series);
            if (view == 1) return trace.At(hour, 5 + series);
            if (view == 2) return trace.At(hour, 8 + series);
            if (view == 3) return (trace.At(hour, 11) - 1) * 100;
            return trace.At(hour, 2 + series) - trace.At(hour, 1);
        }

        void DrawTimeline()
        {
            Fill(new Rect(32, 792, 1536, 76), Card, 10);
            if (Button(new Rect(50, 809, 116, 37), paused ? "Reproducir" : "Pausar", !paused))
            {
                if (hour >= ArticleTrace.Hours) hour = 0;
                paused = !paused;
            }
            if (Button(new Rect(175, 809, 95, 37), "Reiniciar")) { hour = 0; phase = 0; paused = false; }
            if (Button(new Rect(278, 809, 64, 37), "1×", speed == 1)) speed = 1;
            if (Button(new Rect(350, 809, 64, 37), "2×", speed == 2)) speed = 2;
            float x = 442;
            Text(x, 802, 735, 21, "ENSAYO DE 18 h · arrastra para explorar un cambio de consigna o una perturbación", 13, Muted);
            hour = GUI.HorizontalSlider(new Rect(x, 829, 723, 18), hour, 0, ArticleTrace.Hours);
            foreach (float h in Events) Fill(new Rect(x + h / 18 * 713 + 5, 845, 1, 7), Muted);
            Text(1193, 805, 353, 25, Number(hour) + " / 18 h simuladas", 20, Accent, true);
            Text(1193, 834, 353, 20, "Espacio: pausa  ·  1 / 2 / 3: controlador", 13, Muted);
            Text(36, 874, 1518, 20, "Flechas y partículas ilustran el recorrido. La simulación exporta temperaturas, concentración y calor retirado.", 13, Muted);
        }

        void BuildChart()
        {
            if (chart != null) foreach (var texture in chart) Destroy(texture);
            int seriesCount = view == 0 ? 4 : view == 3 ? 2 : 3;
            low = float.PositiveInfinity;
            high = float.NegativeInfinity;
            for (int j = 0; j < seriesCount; j++)
                for (int i = 0; i < trace.Count; i++)
                {
                    float point = trace.PlotPoint(view, j, i);
                    low = Mathf.Min(low, point);
                    high = Mathf.Max(high, point);
                }
            tick = view == 0 ? 2 : view == 1 ? 10 : view == 2 ? 2 : view == 3 ? 10 : 2;
            low = Mathf.Floor((low - tick * .12f) / tick) * tick;
            high = Mathf.Ceil((high + tick * .12f) / tick) * tick;
            if (view == 4 && closeScale) { low = -.75f; high = .75f; tick = .25f; }
            chart = new Texture2D[seriesCount];
            for (int j = 0; j < seriesCount; j++)
            {
                var pixels = new Color32[PlotW * PlotH];
                Color32 color = view == 3 ? (j == 0 ? Solids : Cold) : Series[j];
                bool step = (view == 0 && j == 3) || (view == 3 && j == 0);
                int px = 0;
                int py = PlotY(trace.PlotPoint(view, j, 0));
                for (int i = 1; i < trace.Count; i++)
                {
                    int x = Mathf.RoundToInt((PlotW - 1) * i / (float)(trace.Count - 1));
                    int y = PlotY(trace.PlotPoint(view, j, i));
                    if (step)
                    {
                        RasterLine(pixels, px, py, x, py, color, view == 0);
                        RasterLine(pixels, x, py, x, y, color, false);
                    }
                    else RasterLine(pixels, px, py, x, y, color, false);
                    px = x;
                    py = y;
                }
                chart[j] = new Texture2D(PlotW, PlotH, TextureFormat.RGBA32, false);
                chart[j].SetPixels32(pixels);
                chart[j].Apply();
            }
        }

        int PlotY(float value) => Mathf.RoundToInt((PlotH - 1) * (value - low) / (high - low));

        static void RasterLine(Color32[] pixels, int x0, int y0, int x1, int y1, Color32 color, bool dashed)
        {
            if ((y0 < 0 && y1 < 0) || (y0 >= PlotH && y1 >= PlotH)) return;
            int count = Mathf.Max(1, Mathf.Abs(x1 - x0), Mathf.Abs(y1 - y0));
            for (int i = 0; i <= count; i++)
            {
                int x = Mathf.RoundToInt(Mathf.Lerp(x0, x1, i / (float)count));
                int y = Mathf.RoundToInt(Mathf.Lerp(y0, y1, i / (float)count));
                if (dashed && x % 10 > 5) continue;
                if (y >= 0 && y < PlotH) pixels[y * PlotW + x] = color;
                if (y >= 1 && y <= PlotH) pixels[(y - 1) * PlotW + x] = color;
            }
        }

        IEnumerator Capture()
        {
            Directory.CreateDirectory(captureFolder);
            for (int i = 0; i < 6; i++) yield return null;
            for (int i = 0; i < captureFrames; i++)
            {
                hour = captureFrames == 1 ? captureHour : 18f * i / (captureFrames - 1);
                phase = i / 15f;
                yield return new WaitForEndOfFrame();
                var texture = ScreenCapture.CaptureScreenshotAsTexture();
                File.WriteAllBytes(Path.Combine(captureFolder, $"frame_{i:D4}.png"), texture.EncodeToPNG());
                Destroy(texture);
            }
            Debug.Log($"RXA_CAPTURE_COMPLETE | {captureFrames} | hora {hour}");
            Application.Quit();
        }

        void Text(float x, float y, float w, float h, string value, int font, Color color, bool bold = false)
        {
            label.normal.textColor = color;
            label.fontStyle = bold ? FontStyle.Bold : FontStyle.Normal;
            label.fontSize = font;
            label.alignment = TextAnchor.MiddleLeft;
            GUI.Label(new Rect(x, y, w, h), value, label);
        }

        bool Button(Rect r, string value, bool on = false)
        {
            Fill(r, on ? new Color32(29, 70, 74, 255) : new Color32(29, 48, 67, 255), 6);
            Text(r.x + 10, r.y, r.width - 14, r.height, value, 13, on ? Accent : Ink, on);
            return GUI.Button(r, GUIContent.none, GUIStyle.none);
        }

        static void Fill(Rect area, Color color, float radius = 0) =>
            GUI.DrawTexture(area, Texture2D.whiteTexture, ScaleMode.StretchToFill, true, 0, color, 0, radius);

        void Dot(Vector2 center, float width, Color color)
        {
            var saved = GUI.color;
            GUI.color = color;
            GUI.DrawTexture(new Rect(center.x - width / 2, center.y - width / 2, width, width), disc);
            GUI.color = saved;
        }

        void Key(float x, float y, Color c, string text)
        {
            Fill(new Rect(x, y + 10, 17, 3), c);
            Text(x + 24, y, 355, 23, text, 13, Muted);
        }
    }
}
