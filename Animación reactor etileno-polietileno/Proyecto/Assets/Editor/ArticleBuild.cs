using System;
using System.IO;
using ReactorArticulo;
using UnityEditor;
using UnityEditor.Build.Reporting;
using UnityEditor.SceneManagement;
using UnityEngine;

public static class ArticleBuild
{
    const string Scene = "Assets/Scenes/Reactor_Articulo.unity";

    [MenuItem("TIF Reactor/Crear escena y compilar Windows")]
    public static void BuildWindows()
    {
        var trace = new ArticleTrace();
        Debug.Log($"RXA_DATA | {trace.Count} | MAE {string.Join(", ", trace.Mae)}");
        Directory.CreateDirectory("Assets/Scenes");
        var scene = EditorSceneManager.NewScene(NewSceneSetup.EmptyScene, NewSceneMode.Single);
        var camera = new GameObject("Fondo", typeof(Camera)).GetComponent<Camera>();
        camera.clearFlags = CameraClearFlags.SolidColor;
        camera.backgroundColor = new Color(.039f, .059f, .082f);
        new GameObject("Animación del reactor y curvas Simulink", typeof(ArticleExperience));
        EditorSceneManager.SaveScene(scene, Scene);
        EditorBuildSettings.scenes = new[] { new EditorBuildSettingsScene(Scene, true) };
        PlayerSettings.companyName = "TIF Sistemas de Control Avanzado";
        PlayerSettings.productName = "Reactor de etileno | Artículo y simulación";
        PlayerSettings.defaultScreenWidth = 1600;
        PlayerSettings.defaultScreenHeight = 900;
        PlayerSettings.fullScreenMode = FullScreenMode.Windowed;
        PlayerSettings.resizableWindow = true;
        PlayerSettings.runInBackground = true;
        PlayerSettings.SplashScreen.show = false;
        AssetDatabase.SaveAssets();
        var folder = Path.Combine(Directory.GetParent(Application.dataPath).Parent.FullName, "Aplicacion");
        Directory.CreateDirectory(folder);
        var report = BuildPipeline.BuildPlayer(new BuildPlayerOptions
        {
            scenes = new[] { Scene }, locationPathName = Path.Combine(folder, "Reactor_Articulo.exe"),
            target = BuildTarget.StandaloneWindows64
        });
        if (report.summary.result != BuildResult.Succeeded)
            throw new InvalidOperationException("Error de compilación " + report.summary.result);
        Debug.Log("RXA_BUILD_SUCCEEDED");
    }
}
