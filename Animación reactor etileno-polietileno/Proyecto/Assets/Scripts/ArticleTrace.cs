using System;
using System.Collections.Generic;
using System.Globalization;
using UnityEngine;

namespace ReactorArticulo
{
    public sealed class ArticleTrace
    {
        public const float Hours = 18;
        public const int SampleSeconds = 5;
        public static readonly string[] Controllers = { "PID", "SMC", "AISMC" };
        readonly float[,] data;
        public int Count => data.GetLength(0);
        public readonly double[] Mae = new double[3];
        public readonly float[] MaxError = new float[3];

        public ArticleTrace()
        {
            var asset = Resources.Load<TextAsset>("Datos/curvas_simulink");
            if (!asset) throw new InvalidOperationException("Falta el CSV de Simulink.");
            var rows = asset.text.Split(new[] { '\n' }, StringSplitOptions.RemoveEmptyEntries);
            var columns = new Dictionary<string, int>();
            var header = rows[0].Trim().Trim('\ufeff').Split(',');
            for (int j = 0; j < header.Length; j++) columns.Add(header[j], j);
            string[] names = { "Tiempo_s", "Consigna_K", "T_PID_K", "T_SMC_K", "T_AISMC_K",
                "Tw_PID_K", "Tw_SMC_K", "Tw_AISMC_K", "c_PID_mol_m3", "c_SMC_mol_m3",
                "c_AISMC_mol_m3", "Actividad", "Cf_mol_m3", "q_PID_W", "q_SMC_W", "q_AISMC_W",
                "K_AISMC", "Factor_caudal_gas", "Cambio_Tw_K" };
            var order = Array.ConvertAll(names, n => columns[n]);
            data = new float[rows.Length - 1, names.Length];
            if (Count != 12961) throw new FormatException("Se esperan 12 961 muestras.");
            var previous = new double[3];
            for (int i = 0; i < Count; i++)
            {
                var row = rows[i + 1].Trim().Split(',');
                var reference = double.Parse(row[order[1]], CultureInfo.InvariantCulture);
                for (int j = 0; j < names.Length; j++)
                {
                    double value = double.Parse(row[order[j]], CultureInfo.InvariantCulture);
                    if (double.IsNaN(value) || double.IsInfinity(value))
                        throw new FormatException("El CSV contiene una muestra no finita.");
                    data[i, j] = (float)value;
                    if (j >= 2 && j <= 4)
                    {
                        int controller = j - 2;
                        double error = Math.Abs(value - reference);
                        if (i > 0) Mae[controller] += (previous[controller] + error) / (2 * (Count - 1));
                        previous[controller] = error;
                        MaxError[controller] = Mathf.Max(MaxError[controller], (float)error);
                    }
                }
                if (data[i, 0] != i * SampleSeconds || data[i, 17] != 1 || data[i, 18] != 0)
                    throw new FormatException("El CSV debe corresponder al ensayo de la sección 4.4.");
            }
            if (At(2, 1) != 365 || At(13, 1) != 360 || At(6, 11) != .8f || At(14, 11) != 1.2f)
                throw new FormatException("Consignas o perturbaciones incompatibles con la animación.");
        }

        public float At(float hour, int column)
        {
            double position = Math.Max(0, Math.Min(Count - 1, (double)hour * 3600 / SampleSeconds));
            int i = (int)position;
            if (column == 1 || column == 11 || i == Count - 1) return data[i, column];
            return Mathf.Lerp(data[i, column], data[i + 1, column], (float)(position - i));
        }

        public float PlotPoint(int view, int series, int index)
        {
            switch (view)
            {
                case 0: return data[index, series == 3 ? 1 : 2 + series];
                case 1: return data[index, 5 + series];
                case 2: return data[index, 8 + series];
                case 3: return series == 0 ? (data[index, 11] - 1) * 100 : data[index, 12] - 100;
                default: return data[index, 2 + series] - data[index, 1];
            }
        }
    }
}
