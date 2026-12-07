using UnityEngine;

namespace ReactorArticulo
{
    public sealed partial class ArticleExperience
    {
        static readonly Color Steel = new Color32(135, 160, 182, 255);
        static readonly Color DarkSteel = new Color32(62, 84, 108, 255);
        static readonly Vector2[] HotGas = { new Vector2(302, 302), new Vector2(302, 232), new Vector2(457, 232) };
        static readonly Vector2[] CycloneGas = { new Vector2(509, 222), new Vector2(590, 222), new Vector2(590, 250) };
        static readonly Vector2[] CompGas = { new Vector2(621, 269), new Vector2(645, 269), new Vector2(645, 343) };
        static readonly Vector2[] CycloneSolids = { new Vector2(484, 281), new Vector2(484, 333), new Vector2(363, 333) };
        static readonly Vector2[] ReturnGas = { new Vector2(645, 572), new Vector2(645, 681), new Vector2(302, 681), new Vector2(302, 618) };
        static readonly Vector2[] Feed = { new Vector2(97, 681), new Vector2(302, 681) };
        static readonly Vector2[] Catalyst = { new Vector2(141, 468), new Vector2(141, 519), new Vector2(245, 519) };
        static readonly Vector2[] Product = { new Vector2(362, 576), new Vector2(515, 576), new Vector2(515, 625) };
        static readonly Vector2[] WaterIn = { new Vector2(734, 497), new Vector2(734, 552), new Vector2(677, 552) };
        static readonly Vector2[] WaterOut = { new Vector2(677, 365), new Vector2(734, 365), new Vector2(734, 458) };
        static readonly Vector2[] SignalIn = { new Vector2(362, 380), new Vector2(414, 380), new Vector2(414, 410), new Vector2(448, 410) };
        static readonly Vector2[] SignalOut = { new Vector2(573, 410), new Vector2(588, 410), new Vector2(588, 527), new Vector2(711, 527), new Vector2(711, 552) };

        void DrawSchematic()
        {
            float t = trace.At(hour, 2 + selected);
            float tw = trace.At(hour, 5 + selected);
            float q = trace.At(hour, 13 + selected) / 1000;
            float activity = trace.At(hour, 11);
            var hotTone = Color.Lerp(new Color32(225, 95, 85, 255), new Color32(255, 148, 101, 255), Mathf.InverseLerp(352, 370, t));
            var coldTone = Color.Lerp(new Color32(73, 146, 255, 255), new Color32(112, 221, 255, 255), Mathf.InverseLerp(364, 306, tw));
            Route(HotGas, hotTone, 4);
            Route(CycloneGas, hotTone, 2);
            Route(CompGas, hotTone, 2);
            Route(ReturnGas, coldTone, 8);
            Route(CycloneSolids, Solids, 3);
            Route(Feed, Cold, 4);
            Route(Catalyst, Solids, 3);
            Route(Product, Solids, 4);
            Route(WaterOut, Hot, 3);
            Route(WaterIn, Cold, 3);
            Signal(SignalIn);
            Signal(SignalOut);

            Tag(328, 202, 115, "Gas caliente", Hot);
            Tag(326, 655, 132, "Gas enfriado", Cold);
            Tag(59, 688, 220, "Etileno + gas inerte", Cold);
            Tag(397, 310, 138, "Retorno de sólidos", Solids);
            Tag(397, 629, 200, "Polietileno hacia retiro", Solids);
            Tag(89, 409, 152, "Catalizador", Solids);
            Tag(567, 191, 122, "Compresor", Ink);
            Tag(449, 179, 97, "Ciclón", Ink);
            Text(684, 416, 47, 20, "Servicio", 12, Muted);
            Text(684, 433, 47, 20, "de agua", 12, Muted);

            Vessel(t);
            Dot(new Vector2(414, 380), 32, DarkSteel);
            Text(405, 369, 26, 22, "TI", 13, Ink, true);
            Fill(new Rect(448, 387, 125, 54), new Color32(28, 63, 71, 255), 6);
            Text(458, 390, 112, 22, ArticleTrace.Controllers[selected], 18, Series[selected], true);
            Text(458, 414, 111, 20, "Mando sobre Tᵥ", 11, Muted);
            Text(398, 449, 190, 21, "Temperatura medida", 12, Muted);
            Text(398, 471, 190, 26, Number(t) + " K", 22, Ink, true);
            Text(398, 505, 190, 20, "Calor retirado", 12, Muted);
            Text(398, 526, 190, 27, Number(q, "F1") + " kW", 21, Accent, true);

            Fill(new Rect(457, 211, 52, 43), DarkSteel, 5);
            for (int j = 0; j < 21; j++)
                Fill(new Rect(459 + j * 1.14f, 253 + j * 1.32f, 48 - 2.28f * j, 2), Steel);
            Stroke(new Vector2(465, 238), new Vector2(500, 220), 2, Hot);
            Stroke(new Vector2(474, 223), new Vector2(497, 242), 2, Solids);
            Dot(new Vector2(594, 268), 57, DarkSteel);
            Dot(new Vector2(594, 268), 40, Steel);
            for (int j = 0; j < 3; j++)
            {
                float theta = phase * 2 + j * Mathf.PI * 2 / 3;
                Stroke(new Vector2(594, 268), new Vector2(594 + Mathf.Cos(theta) * 15, 268 + Mathf.Sin(theta) * 15), 5, DarkSteel);
            }
            Dot(new Vector2(594, 268), 9, Ink);

            Fill(new Rect(612, 343, 66, 229), Steel, 12);
            Fill(new Rect(619, 353, 52, 209), new Color32(26, 45, 62, 255), 4);
            for (int j = 0; j < 8; j++)
                Fill(new Rect(623 + j * 6, 358, 3, 199), Color.Lerp(Cold, Hot, (j % 3) * .35f));
            Fill(new Rect(607, 350, 76, 7), DarkSteel, 2);
            Fill(new Rect(607, 558, 76, 7), DarkSteel, 2);
            Text(584, 580, 153, 21, "Intercambiador", 14, Ink, true);
            Text(584, 603, 153, 21, "T agua " + Number(tw, "F1") + " K", 14, Cold, true);
            Dot(new Vector2(734, 478), 36, DarkSteel);
            Stroke(new Vector2(723, 472), new Vector2(741, 478), 2, Cold);
            Stroke(new Vector2(741, 478), new Vector2(723, 485), 2, Cold);
            Valve(new Vector2(711, 552), Cold);
            Valve(new Vector2(706, 365), Hot);
            Valve(new Vector2(420, 576), Solids);
            Valve(new Vector2(480, 576), Solids);
            Fill(new Rect(435, 559, 31, 12), DarkSteel, 3);
            Text(414, 584, 111, 19, "Retiro cíclico", 11, Muted);

            Fill(new Rect(123, 437, 36, 38), DarkSteel, 5);
            Fill(new Rect(128, 444, 26, 27), Color.Lerp(new Color32(116, 79, 42, 255), Solids,
                Mathf.InverseLerp(.75f, 1.25f, activity)), 3);
            Text(89, 476, 150, 22, Number(activity * 100, "F0") + " % de actividad", 12, Solids);
            Key(57, 730, Hot, "Gas caliente / agua de retorno");
            Key(300, 730, Cold, "Gas enfriado / agua de entrada");
            Key(548, 730, Solids, "Sólidos");
        }

        void Vessel(float temperature)
        {
            var body = new Rect(245, 305, 118, 314);
            Fill(body, DarkSteel, 39);
            Fill(new Rect(251, 311, 106, 303), Steel, 36);
            Fill(new Rect(256, 330, 96, 265), new Color32(24, 37, 50, 255), 11);
            var bedColor = Color.Lerp(new Color32(197, 158, 96, 255), new Color32(253, 157, 89, 255),
                Mathf.InverseLerp(352, 370, temperature));
            for (int i = 0; i < 47; i++)
            {
                float x = 262 + (i * 37 % 83) + Mathf.Sin(phase * 1.7f + i * 1.3f) * 3;
                float y = 446 + (i * 31 % 132) + Mathf.Sin(phase * 2.3f + i * .9f) * 5;
                Dot(new Vector2(x, y), 4 + i % 4, bedColor);
            }
            for (int i = 0; i < 11; i++)
            {
                float x = 267 + i * 27 % 75;
                float y = 582 - Mathf.Repeat(phase * 28 + i * 24, 210);
                Dot(new Vector2(x, y), 5, new Color(Cold.r, Cold.g, Cold.b, .7f));
            }
            Fill(new Rect(240, 324, 128, 9), DarkSteel, 2);
            Fill(new Rect(240, 593, 128, 9), DarkSteel, 2);
            for (int i = 0; i < 12; i++) Fill(new Rect(258 + i * 8, 580, 4, 2), Cold);
            Text(263, 390, 88, 20, "LECHO", 15, Ink, true);
            Text(263, 410, 94, 20, "FLUIDIZADO", 12, Ink, true);
        }

        void Route(Vector2[] path, Color color, int particles)
        {
            float total = 0;
            for (int i = 1; i < path.Length; i++)
            {
                Stroke(path[i - 1], path[i], 8, new Color32(47, 65, 82, 255));
                Stroke(path[i - 1], path[i], 2, new Color(color.r, color.g, color.b, .72f));
                total += Vector2.Distance(path[i - 1], path[i]);
            }
            for (int i = 0; i < particles; i++)
            {
                float distance = Mathf.Repeat(phase * 47 + (i + .17f) * total / particles, total);
                for (int j = 1; j < path.Length; j++)
                {
                    float length = Vector2.Distance(path[j - 1], path[j]);
                    if (distance <= length || j == path.Length - 1)
                    {
                        Dot(Vector2.Lerp(path[j - 1], path[j], distance / length), 8, color);
                        break;
                    }
                    distance -= length;
                }
            }
            var direction = (path[path.Length - 1] - path[path.Length - 2]).normalized;
            var end = path[path.Length - 1] - direction * 3;
            var side = new Vector2(direction.y, -direction.x);
            Stroke(end - direction * 9 + side * 5, end, 2, color);
            Stroke(end - direction * 9 - side * 5, end, 2, color);
        }

        static void Signal(Vector2[] route)
        {
            for (int j = 1; j < route.Length; j++)
            {
                float length = Vector2.Distance(route[j - 1], route[j]);
                for (float x = 0; x < length; x += 8)
                    Stroke(Vector2.Lerp(route[j - 1], route[j], x / length),
                        Vector2.Lerp(route[j - 1], route[j], Mathf.Min(length, x + 4) / length), 1.5f, Accent);
            }
        }

        static void Stroke(Vector2 start, Vector2 end, float width, Color color)
        {
            var matrix = GUI.matrix;
            var v = end - start;
            var rotation = Quaternion.Euler(0, 0, Mathf.Atan2(v.y, v.x) * Mathf.Rad2Deg);
            GUI.matrix = matrix * Matrix4x4.TRS(start, rotation, Vector3.one)
                * Matrix4x4.Translate(-start);
            Fill(new Rect(start.x, start.y - width / 2, v.magnitude, width), color);
            GUI.matrix = matrix;
        }

        void Valve(Vector2 at, Color color)
        {
            Dot(at, 17, DarkSteel);
            Stroke(at + new Vector2(-8, -5), at + new Vector2(8, 5), 2, color);
            Stroke(at + new Vector2(-8, 5), at + new Vector2(8, -5), 2, color);
        }

        void Tag(float x, float y, float width, string value, Color color)
        {
            Fill(new Rect(x, y, width, 22), new Color32(16, 31, 46, 255), 4);
            Text(x + 7, y, width - 11, 22, value, 12, color, true);
        }
    }
}
