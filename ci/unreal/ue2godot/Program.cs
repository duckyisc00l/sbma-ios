// Unreal level -> files Godot can use (skill step X4).
// Usage: ue2godot <paks dir> <EGame, e.g. GAME_UE4_16> <out dir> [content prefix, e.g. MyProject2/Content]
// Writes <out>/meshes/<path>.glb (static meshes with their textures), <out>/levels/<map>.json (every mesh
// placed in the level with its world position/rotation/scale, already in glTF/Godot axes and metres),
// and <out>/summary.txt. Coordinates go through the same Gltf.SwapYZ the mesh writer uses, so they match.
using System.Text.Json;
using Serilog;
using CUE4Parse.Compression;
using CUE4Parse.FileProvider;
using CUE4Parse.UE4.Assets.Exports;
using CUE4Parse.UE4.Assets.Exports.StaticMesh;
using CUE4Parse.UE4.Objects.Core.Math;
using CUE4Parse.UE4.Objects.Engine;
using CUE4Parse.UE4.Objects.UObject;
using CUE4Parse.UE4.Versions;
using CUE4Parse_Conversion;
using CUE4Parse_Conversion.Dto;
using CUE4Parse_Conversion.Options;
using CUE4Parse_Conversion.Writers.Gltf;

var (paks, gameName, outDir) = (args[0], args[1], Path.GetFullPath(args[2]));
var prefix = args.Length > 3 ? args[3] : null;
Serilog.Log.Logger = new Serilog.LoggerConfiguration().MinimumLevel.Warning().WriteTo.Console().CreateLogger();
CUE4Parse.CUE4ParseLog.UseLogger(Serilog.Log.Logger);
await ZlibHelper.InitializeAsync();
try { await OodleHelper.InitializeAsync(); } catch (Exception e) { Console.WriteLine("oodle: " + e.Message); }   // UE5 IoStore is usually Oodle-compressed
var provider = new DefaultFileProvider(paks, SearchOption.AllDirectories,
    new VersionContainer(Enum.Parse<EGame>(gameName)), StringComparer.OrdinalIgnoreCase);
// UE5 cooks properties "unversioned": reading them needs the game's type mappings (.usmap or .jmap) in MAPPINGS
if (Environment.GetEnvironmentVariable("MAPPINGS") is { Length: > 0 } mp)
    provider.MappingsContainer = mp.EndsWith(".jmap") ? new CUE4Parse.MappingsProvider.Jmap.JmapTypeMappingsProvider(mp)
        : new CUE4Parse.MappingsProvider.Usmap.FileUsmapTypeMappingsProvider(mp);
provider.Initialize();
provider.Mount();
provider.PostMount();
provider.LoadVirtualPaths();
var summary = new List<string> { $"files: {provider.Files.Count}" };
// what got mounted (IoStore .utoc needs its matching .ucas and global.utoc; an encrypted one stays unloaded)
foreach (var v in provider.MountedVfs) summary.Add($"mounted {v.Name}: {v.FileCount} files, encrypted index {v.IsEncrypted}");
foreach (var v in provider.UnloadedVfs) summary.Add($"NOT mounted {v.Name}: encrypted index {v.IsEncrypted}");
summary.Add("by type: " + string.Join(" ", provider.Files.Keys.GroupBy(k => Path.GetExtension(k).ToLowerInvariant()).OrderByDescending(g => g.Count()).Take(12).Select(g => $"{g.Key}={g.Count()}")));
summary.Add("top folders: " + string.Join(" ", provider.Files.Keys.GroupBy(k => string.Join('/', k.Split('/').Take(3))).OrderByDescending(g => g.Count()).Take(10).Select(g => $"{g.Key}={g.Count()}")));

bool IsGame(string p) => prefix is null
    ? !p.StartsWith("Engine/", StringComparison.OrdinalIgnoreCase)
    : p.StartsWith(prefix, StringComparison.OrdinalIgnoreCase);
var maps = provider.Files.Keys.Where(k => k.EndsWith(".umap", StringComparison.OrdinalIgnoreCase) && IsGame(k)).OrderBy(k => k).ToList();
summary.Add($"maps: {maps.Count}: {string.Join(", ", maps.Take(40))}");
// UE5 World Partition: a cooked map's content sits in cells <Map>/_Generated_/<cell>.umap; put them into <Map>.json
static string Owner(string m) { var i = m.IndexOf("/_Generated_/", StringComparison.OrdinalIgnoreCase); return i < 0 ? m : m[..i] + ".umap"; }
var levelOut = new Dictionary<string, (List<object> placed, List<object> lights, int actors, int cells)>();

var meshes = new Dictionary<string, UStaticMesh>(StringComparer.OrdinalIgnoreCase);
var actorLists = new Dictionary<string, List<object>>();
var bspByMap = new Dictionary<string, List<object>>();
var lmByComp = new Dictionary<string, object>();   // "map|actor|component" -> lightmap info
object? LmInfo(CUE4Parse.UE4.Assets.Exports.BuildData.FLightMap? lm)
{
    if (lm is not CUE4Parse.UE4.Assets.Exports.BuildData.FLightMap2D l2 || l2.Textures == null || l2.Textures.Length == 0) return null;
    if (!l2.Textures[0].TryLoad<CUE4Parse.UE4.Assets.Exports.Texture.UTexture>(out var t)) return null;
    float[] V4(FVector4 v) => [v.X, v.Y, v.Z, v.W];
    // lightmaps are several textures inside one <map>_BuiltData package: exported as <package>/<texture name>.png
    var pkg = t.GetPathName().Split('.')[0];
    var texPath = pkg.EndsWith("/" + t.Name) ? pkg : pkg + "/" + t.Name;
    return new { tex = texPath, scale = new[] { l2.CoordinateScale?.X ?? 1, l2.CoordinateScale?.Y ?? 1 }, bias = new[] { l2.CoordinateBias?.X ?? 0, l2.CoordinateBias?.Y ?? 0 },
        sv = l2.ScaleVectors?.Select(V4).ToArray(), av = l2.AddVectors?.Select(V4).ToArray() };
}
var bspMats = new Dictionary<int, object?>();
int MatKey(FPackageIndex? mp)
{
    var k = mp?.Index ?? 0;
    if (!bspMats.ContainsKey(k)) bspMats[k] = Mats(new[] { mp }, null).FirstOrDefault();
    return k;
}
var skels = new Dictionary<string, CUE4Parse.UE4.Assets.Exports.SkeletalMesh.USkeletalMesh>(StringComparer.OrdinalIgnoreCase);
var boxesByMap = new Dictionary<string, List<object>>();
var landscapes = new List<CUE4Parse.UE4.Assets.Exports.Actor.ALandscapeProxy>();
var landscapePlaced = new List<object>();
Directory.CreateDirectory(Path.Combine(outDir, "levels"));
foreach (var map in maps)
{
    var objPath = map[..^5] + "." + Path.GetFileNameWithoutExtension(map);
    UWorld world;
    try { world = provider.LoadPackageObject<UWorld>(objPath); }
    catch (Exception e)
    {
        summary.Add($"{map}: can't load ({e.Message})");
        if (e is CUE4Parse.UE4.Exceptions.MappingException && summary.Count(x => x.StartsWith("  classes")) < 3)
            try
            {
                var pkg = (CUE4Parse.UE4.Assets.IoPackage)provider.LoadPackage(map);
                summary.Add("  classes in it: " + string.Join(" ", pkg.ExportMap.Select(x => pkg.ResolveObjectIndex(x.ClassIndex)?.Name.Text ?? "?").GroupBy(n => n).OrderByDescending(g => g.Count()).Take(25).Select(g => $"{g.Key}={g.Count()}")));
            }
            catch (Exception e2) { summary.Add("  classes: " + e2.Message); }
        continue;
    }
    WorldDto dto;
    try { dto = new WorldDto(world); }
    catch (Exception e) { summary.Add($"{map}: can't read level ({e.Message})"); continue; }
    var key = Owner(map);
    if (!levelOut.TryGetValue(key, out var lo)) lo = levelOut[key] = (new List<object>(), new List<object>(), 0, 0);
    var placed = lo.placed;
    if (!boxesByMap.TryGetValue(key, out var boxes)) boxes = boxesByMap[key] = new List<object>();
    var lights = lo.lights;
    levelOut[key] = (placed, lights, lo.actors + dto.Actors.Count, lo.cells + (key == map ? 0 : 1));
    void Walk(SceneComponentDto c, FTransform parent)
    {
        var w = c.Transform * parent;   // UE: child relative * parent world
        object Xf() => new
        {
            pos = V(Gltf.SwapYZ(w.Translation * 0.01f)),
            rot = Q(Gltf.SwapYZ(w.Rotation)),
            scale = V(Gltf.SwapYZ(w.Scale3D)),
        };
        switch (c)
        {
            case InstancedStaticMeshComponentDto ism when ism.MeshPtr.TryLoad<UStaticMesh>(out var im):
                meshes[im.GetPathName()] = im;
                foreach (var t in ism.Transforms)
                {
                    var iw = t * w;
                    placed.Add(new { name = c.Name, mesh = MeshFile(im), pos = V(Gltf.SwapYZ(iw.Translation * 0.01f)), rot = Q(Gltf.SwapYZ(iw.Rotation)), scale = V(Gltf.SwapYZ(iw.Scale3D)) });
                }
                break;
            case StaticMeshComponentDto smc when smc.MeshPtr.TryLoad<UStaticMesh>(out var sm):
                meshes[sm.GetPathName()] = sm;
                placed.Add(new { name = c.Name, actor = c.Owner?.Name, visible = (c as PrimitiveComponentDto)?.IsVisible ?? true, mesh = MeshFile(sm), xf = Xf(),
                    mats = Mats(smc.OverrideMaterials, sm.StaticMaterials.Select(x => x.MaterialInterface).ToArray()) });
                break;
            case SkeletalMeshComponentDto skc when skc.MeshPtr.TryLoad<CUE4Parse.UE4.Assets.Exports.SkeletalMesh.USkeletalMesh>(out var skm):
                skels[skm.GetPathName()] = skm;
                string? anim = null;
                try { anim = skc.AnimationData?.AnimToPlay?.ToString(); } catch { }
                placed.Add(new { name = c.Name, actor = c.Owner?.Name, visible = skc.IsVisible, skel = true, anim, mesh = MeshFileOf(skm.GetPathName()), xf = Xf(),
                    mats = Mats(skc.OverrideMaterials, skm.Materials) });
                break;
            case BoxComponentDto box:
                boxes.Add(new { name = c.Name, actor = c.Owner?.Name, extent = V(Gltf.SwapYZ(box.BoxExtent * 0.01f)), xf = Xf() });
                break;
            case SphereComponentDto sph:
                boxes.Add(new { name = c.Name, actor = c.Owner?.Name, radius = sph.SphereRadius * 0.01f, xf = Xf() });
                break;
            case LightComponentBaseDto:
                lights.Add(new { name = c.Name, actor = c.Owner?.Name, kind = c.GetType().Name.Replace("ComponentDto", ""), xf = Xf() });
                break;
        }
        foreach (var child in c.Children) Walk(child, w);
        foreach (var a in c.AttachedActors) if (a.RootComponent is { } r) Walk(r, w);
    }
    var kinds = new Dictionary<string, int>();
    void Count(SceneComponentDto c) { var k = c.GetType().Name; kinds[k] = kinds.GetValueOrDefault(k) + 1; foreach (var ch in c.Children) Count(ch); }
    foreach (var actor in dto.Actors)
        if (actor.RootComponent is { } root) { Walk(root, FTransform.Identity); Count(root); }
    // sub-levels streamed in by this map (UE4-style level streaming)
    foreach (var sl in dto.StreamingLevels)
    {
        try { foreach (var a in new WorldDto(sl.World).Actors) if (a.RootComponent is { } r) Walk(r, FTransform.Identity); }
        catch (Exception e) { summary.Add($"  streaming level {sl.World.Name}: {e.Message}"); }
    }
    // every actor with its class, world transform and saved settings (for rebuilding gameplay), and landscapes
    try
    {
        var lvl = world.PersistentLevel.Load<CUE4Parse.UE4.Objects.Engine.ULevel>();
        var acts = new List<object>();
        // baked lighting: the level's MapBuildDataRegistry (in <map>_BuiltData) has a lightmap per component
        CUE4Parse.UE4.Assets.Exports.BuildData.UMapBuildDataRegistry? registry = null;
        try
        {
            if (lvl!.TryGetValue(out FPackageIndex mbd, "MapBuildData")) mbd.TryLoad(out registry);
            if (registry == null)
            {
                var pkgName = map[..^5] + "_BuiltData";
                foreach (var e in provider.LoadPackage(pkgName + ".uasset").GetExports())
                    if (e is CUE4Parse.UE4.Assets.Exports.BuildData.UMapBuildDataRegistry r) { registry = r; break; }
            }
        }
        catch (Exception e) { summary.Add($"  lightmaps {Path.GetFileName(key)}: no registry ({e.Message})"); }
        summary.Add($"  lightmaps {Path.GetFileName(key)}: registry {(registry != null ? $"{registry.MeshBuildData?.Count ?? 0} meshes" : "none")}");
        var withMeshes = placed.Select(x => JsonSerializer.SerializeToNode(x)!["actor"]?.ToString() ?? "").ToHashSet();
        foreach (var ptr in lvl!.Actors)
        {
            if (ptr == null || !ptr.TryLoad<UObject>(out var a)) continue;
            var t = FTransform.Identity;
            if (a.GetOrDefault<CUE4Parse.UE4.Objects.UObject.FPackageIndex?>("RootComponent") is { } rc && rc.TryLoad<CUE4Parse.UE4.Assets.Exports.Component.USceneComponent>(out var sc))
                try { t = sc.GetAbsoluteTransform(); } catch { t = sc.GetRelativeTransform(); }
            if (registry?.MeshBuildData != null)
            {
                var cps = new List<FPackageIndex?> { a.GetOrDefault<FPackageIndex?>("StaticMeshComponent"), a.GetOrDefault<FPackageIndex?>("RootComponent") };
                cps.AddRange(a.GetOrDefault<FPackageIndex?[]>("InstanceComponents", []));
                cps.AddRange(a.GetOrDefault<FPackageIndex?[]>("BlueprintCreatedComponents", []));
                foreach (var cp in cps)
                    if (cp != null && cp.TryLoad<CUE4Parse.UE4.Assets.Exports.Component.StaticMesh.UStaticMeshComponent>(out var smo) && smo.LODData is { Length: > 0 }
                        && registry.MeshBuildData.TryGetValue(smo.LODData[0].MapBuildDataId, out var bd) && LmInfo(bd.LightMap) is { } li)
                        lmByComp[$"{key}|{a.Name}|{smo.Name}"] = li;
            }
            // collision/trigger shapes the actor owns (TriggerBox CollisionComponent, Blueprint "Box" components):
            // the level's instance, its real BoxExtent (instance, else its template chain, else the class default 32)
            var shapeSeen = new HashSet<string>();
            var shapePtrs = a.Properties.Where(pt => pt.Tag?.GenericValue is FPackageIndex).Select(pt => (FPackageIndex)pt.Tag!.GenericValue!).ToList();
            shapePtrs.AddRange(a.GetOrDefault<FPackageIndex?[]>("BlueprintCreatedComponents", []).Where(x => x != null)!);
            foreach (var sp in shapePtrs)
            {
                try
                {
                    if (!sp.TryLoad<CUE4Parse.UE4.Assets.Exports.Component.UShapeComponent>(out var shp) || !shapeSeen.Add(shp.Name)) continue;
                    object? Chain(string prop)
                    {
                        for (UObject? o = shp; o != null; o = o.Template?.Object?.Value)
                            foreach (var p in o.Properties) if (p.Name.Text == prop) return p.Tag?.GenericValue is CUE4Parse.UE4.Assets.Objects.FScriptStruct ss ? ss.StructType : p.Tag?.GenericValue;
                        return null;
                    }
                    var sw = shp.GetAbsoluteTransform();
                    object sxf = new { pos = V(Gltf.SwapYZ(sw.Translation * 0.01f)), rot = Q(Gltf.SwapYZ(sw.Rotation)), scale = V(Gltf.SwapYZ(sw.Scale3D)) };
                    if (shp is CUE4Parse.UE4.Assets.Exports.Component.USphereComponent)
                        boxes.Add(new { name = shp.Name, actor = a.Name, radius = (Chain("SphereRadius") is float r ? r : 32f) * 0.01f, xf = sxf });
                    else if (shp is CUE4Parse.UE4.Assets.Exports.Component.UBoxComponent)
                    {
                        var ext = Chain("BoxExtent") is FVector bv ? bv : new FVector(32, 32, 32);
                        boxes.Add(new { name = shp.Name, actor = a.Name, extent = V(Gltf.SwapYZ(ext * 0.01f)), xf = sxf, src = Chain("BoxExtent") is FVector ? "set" : "default" });
                    }
                }
                catch (Exception e) { summary.Add($"  shape {a.Name}: {e.Message}"); }
            }
            var props = new Dictionary<string, string>();
            foreach (var pt in a.Properties.Take(60))
            {
                var name = pt.Name.Text;
                if (name is "RootComponent" or "BlueprintCreatedComponents" or "InstanceComponents" or "ActorLabel" or "LandscapeComponents" or "CollisionComponents") continue;
                string v; try { v = Val(pt.Tag?.GenericValue, 0); } catch { v = "?"; }
                if (v.Length > 300) v = v[..300];
                props[name] = v;
            }
            // Blueprint actors (pickups, doors, SpongeBob, the player): their models come from the class's
            // construction script (SCS) and inherited-component overrides, not from the level itself
            if ((a.Class?.GetPathName() ?? "").StartsWith(prefix ?? "#") && !withMeshes.Contains(a.Name))
            {
                var before = placed.Count;
                try { BlueprintParts(a, t, placed); } catch (Exception e) { summary.Add($"  bp parts {a.Name}: {e.Message}"); }
                summary.Add($"  bp parts {a.Name} ({a.ExportType}): {placed.Count - before}");
            }
            acts.Add(new
            {
                name = a.Name,
                label = (a as CUE4Parse.UE4.Assets.Exports.Actor.AActor)?.ActorLabel,
                cls = a.ExportType,
                clsPath = a.Class?.GetPathName(),
                pos = V(Gltf.SwapYZ(t.Translation * 0.01f)),
                rot = Q(Gltf.SwapYZ(t.Rotation)),
                scale = V(Gltf.SwapYZ(t.Scale3D)),
                props,
            });
            if (a is CUE4Parse.UE4.Assets.Exports.Actor.ALandscapeProxy lp)
            {
                landscapes.Add(lp);
                landscapePlaced.Add(new { map = key, path = lp.GetPathName(), pos = V(Gltf.SwapYZ(t.Translation * 0.01f)), rot = Q(Gltf.SwapYZ(t.Rotation)), scale = V(Gltf.SwapYZ(t.Scale3D)) });
            }
        }
        actorLists[key] = acts;
        // BSP brush geometry (walls, floors and ceilings built in the level editor): rebuild it as triangles, grouped
        // like Unreal draws it (model component elements: one material and one baked lightmap each)
        try
        {
            if (lvl.Model?.TryLoad<CUE4Parse.UE4.Objects.Engine.UModel>(out var model) == true && model.Nodes != null)
            {
                var vb = model.VertexBuffer?.Vertices;
                var outGroups = new List<object>(); int polys = 0; var done = new HashSet<int>();
                void AddNode(int ni, List<float> gp, List<float> guv, List<float> gn, List<float> gl)
                {
                    var node = model.Nodes[ni];
                    if (node.NumVertices < 3 || node.iSurf < 0 || node.iSurf >= model.Surfs.Length) return;
                    var surf = model.Surfs[node.iSurf];
                    var nrm = surf.vNormal >= 0 && surf.vNormal < model.Vectors.Length ? model.Vectors[surf.vNormal] : FVector.UpVector;
                    var pts = new List<FVector>(); var uvs = new List<(float, float)>(); var lus = new List<(float, float)>();
                    for (var i = 0; i < node.NumVertices; i++)
                    {
                        var pv = model.Points[model.Verts[node.iVertPool + i].pVertex]; pts.Add(pv);
                        if (vb != null && node.iVertexIndex + i < vb.Length)
                        { var mv = vb[node.iVertexIndex + i]; uvs.Add((mv.TexCoord.X, mv.TexCoord.Y)); lus.Add((mv.ShadowTexCoord.X, mv.ShadowTexCoord.Y)); }
                        else
                        {
                            var b = model.Points[surf.pBase];
                            uvs.Add((((pv - b) | model.Vectors[surf.vTextureU]) / 128f, ((pv - b) | model.Vectors[surf.vTextureV]) / 128f)); lus.Add((0, 0));
                        }
                    }
                    for (var i = 1; i + 1 < pts.Count; i++)   // triangle fan
                        foreach (var k in new[] { 0, i, i + 1 })
                        {
                            var q = Gltf.SwapYZ(pts[k] * 0.01f); gp.AddRange([q.X, q.Y, q.Z]);
                            gul(guv, uvs[k]); gul(gl, lus[k]);
                            var nn = Gltf.SwapYZ(nrm); gn.AddRange([nn.X, nn.Y, nn.Z]);
                        }
                    polys++; done.Add(ni);
                }
                static void gul(List<float> l, (float, float) v) { l.Add(v.Item1); l.Add(v.Item2); }
                int withLm = 0;
                foreach (var mcp in lvl.ModelComponents ?? [])
                {
                    if (mcp == null || !mcp.TryLoad<CUE4Parse.UE4.Assets.Exports.Component.UModelComponent>(out var mc)) continue;
                    foreach (var el in mc.Elements)
                    {
                        List<float> gp = new(), guv = new(), gn = new(), gl = new();
                        foreach (var ni in el.Nodes) if (ni < model.Nodes.Length) AddNode(ni, gp, guv, gn, gl);
                        object? lm = null;
                        if (el.MapBuildDataId is { } id && registry?.MeshBuildData?.TryGetValue(id, out var bd) == true) lm = LmInfo(bd.LightMap);
                        if (lm != null) withLm++;
                        if (gp.Count > 0) outGroups.Add(new { mat = bspMats.ContainsKey(MatKey(el.Material)) ? bspMats[MatKey(el.Material)] : null, p = gp, uv = guv, n = gn, luv = gl, lm });
                    }
                }
                // nodes no element drew (older levels): one group per material, no lightmap
                var rest = new Dictionary<int, (List<float> p, List<float> uv, List<float> n, List<float> l)>();
                for (var ni = 0; ni < model.Nodes.Length; ni++)
                {
                    if (done.Contains(ni)) continue;
                    var nd = model.Nodes[ni]; if (nd.NumVertices < 3 || nd.iSurf < 0 || nd.iSurf >= model.Surfs.Length) continue;
                    var mk = MatKey(model.Surfs[nd.iSurf].Material);
                    if (!rest.TryGetValue(mk, out var g)) rest[mk] = g = (new(), new(), new(), new());
                    AddNode(ni, g.p, g.uv, g.n, g.l);
                }
                foreach (var (mk, g) in rest) outGroups.Add(new { mat = bspMats.GetValueOrDefault(mk), p = g.p, uv = g.uv, n = g.n, luv = g.l, lm = (object?)null });
                bspByMap[key] = outGroups;
                summary.Add($"  BSP {Path.GetFileName(key)}: {polys} polygons in {outGroups.Count} groups, {withLm} with lightmaps, vertex buffer {(vb != null ? vb.Length : 0)}");
            }
        }
        catch (Exception e) { summary.Add($"  BSP {Path.GetFileName(key)} failed: {e.Message}"); }
    }
    catch (Exception e) { summary.Add($"{map}: actor list failed: {e.Message}"); }
    summary.Add($"{map}: {dto.Actors.Count} actors, {dto.StreamingLevels.Count} streaming levels, placed so far for {Path.GetFileName(key)}: {placed.Count} meshes, {lights.Count} lights; components {string.Join(" ", kinds.OrderByDescending(k => k.Value).Take(8).Select(k => $"{k.Key.Replace("ComponentDto", "")}={k.Value}"))}");
}

// file flags of a working mesh vs. a failing one (cooked / editor data stripped / version)
foreach (var m in meshes.Values.OrderBy(m => m.RenderData?.LODs is null).Take(1).Concat(meshes.Values.Where(m => m.RenderData?.LODs is null).Take(1)))
{
    try
    {
        var pkg = provider.LoadPackage(m.GetPathName().Split('.')[0]) as CUE4Parse.UE4.Assets.Package;
        summary.Add($"{(m.RenderData?.LODs is null ? "FAIL" : "OK  ")} {m.GetPathName()}: flags={pkg?.Summary.PackageFlags} ue4ver={pkg?.Summary.FileVersionUE.FileVersionUE4} licensee={pkg?.Summary.FileVersionLicenseeUE} bCooked={m.bCooked} engine={pkg?.Summary.SavedByEngineVersion}");
    }
    catch (Exception e) { summary.Add("flags read failed: " + e.Message); }
}

// why a mesh has no render data: dump the first one that doesn't
foreach (var m in meshes.Values.Where(m => m.RenderData?.LODs is null).Take(1))
{
    summary.Add($"no LODs in {m.GetPathName()}: RenderData={(m.RenderData is null ? "null" : "set")}");
    try { summary.Add(Newtonsoft.Json.JsonConvert.SerializeObject(m, Newtonsoft.Json.Formatting.None)[..Math.Min(1500, Newtonsoft.Json.JsonConvert.SerializeObject(m).Length)]); }
    catch (Exception e) { summary.Add("dump failed: " + e.Message); }
}

// export every used mesh as glTF (textures decoded, ETC1 included)
var session = new ExportSession { MaxDegreeOfParallelism = Environment.ProcessorCount };
foreach (var m in meshes.Values) session.Add(m);
foreach (var l in landscapes) session.Add(l);
foreach (var k in skels.Values) session.Add(k);
var results = await session.RunAsync(Path.Combine(outDir, "meshes"), new ExportOptions(meshFormat: EMeshFormat.Gltf2, textureFormat: ETextureFormat.Png));
summary.Add($"meshes exported: {results.Count(r => r.Success)} of {meshes.Count}");
foreach (var r in results.Where(r => !r.Success).Take(15)) summary.Add($"  failed {r.ObjectPath}: {r.Error?.Message}");
foreach (var r in results.Where(r => r.Success).Take(5)) summary.Add($"  ok {r.ObjectPath} -> {string.Join(", ", r.DiskFilePaths ?? [])}");
foreach (var r in results.Where(r => r.ObjectPath.Contains("Landscape", StringComparison.OrdinalIgnoreCase))) summary.Add($"  landscape {r.Success} {r.ObjectPath} -> {string.Join(", ", r.DiskFilePaths ?? [])} {r.Error?.Message}");
var meshDir = Path.Combine(outDir, "meshes");
var written = new Dictionary<string, string>(StringComparer.OrdinalIgnoreCase);
foreach (var r in results.Where(r => r.Success))
    if (r.DiskFilePaths?.FirstOrDefault(f => f.EndsWith(".glb") || f.EndsWith(".gltf")) is { } f)
        written[MeshFileOf(r.ObjectPath)] = "/" + Path.GetRelativePath(meshDir, f).Replace('\\', '/');
foreach (var (map, lo) in levelOut)
{
    var fixedMeshes = lo.placed.Select(o => { var d = JsonSerializer.SerializeToNode(o)!.AsObject(); var m = (string)d["mesh"]!; if (written.TryGetValue(m, out var w)) d["mesh"] = w;
        if (lmByComp.TryGetValue($"{map}|{d["actor"]}|{d["name"]}", out var li)) d["lm"] = JsonSerializer.SerializeToNode(li); return d; }).ToList();
    summary.Add($"  lightmaps used in {Path.GetFileName(map)}: {fixedMeshes.Count(x => x["lm"] != null)} of {fixedMeshes.Count} meshes");
    await File.WriteAllTextAsync(Path.Combine(outDir, "levels", Path.GetFileNameWithoutExtension(map) + ".json"),
        JsonSerializer.Serialize(new { map, actors = lo.actors, cells = lo.cells, meshes = fixedMeshes, lights = lo.lights, objects = actorLists.GetValueOrDefault(map) ?? new List<object>(), boxes = boxesByMap.GetValueOrDefault(map) ?? new List<object>(), bsp = bspByMap.GetValueOrDefault(map) ?? new List<object>(), landscapes = landscapePlaced.Where(x => JsonSerializer.SerializeToNode(x)!.AsObject()["map"]!.ToString() == map).ToList() }, new JsonSerializerOptions { WriteIndented = true }));
    summary.Add($"level {map}: {lo.actors} actors in {lo.cells} World Partition cells + main, {lo.placed.Count} placed meshes, {lo.lights.Count} lights");
    // the level's look: sky light, fog, post-process, sky blueprint, lights' settings (raw properties, for the rebuild)
    var envTypes = new[] { "SkyLightComponent", "ExponentialHeightFogComponent", "AtmosphericFogComponent", "PostProcessVolume", "PostProcessComponent", "DirectionalLightComponent", "PointLightComponent", "SpotLightComponent", "MaterialInstanceDynamic", "CameraComponent", "WorldSettings" };
    var env = new List<string>();
    try
    {
        foreach (var e in provider.LoadPackage(map).GetExports())
            if (envTypes.Contains(e.ExportType) || e.ExportType.Contains("Sky"))
            {
                var js = Newtonsoft.Json.JsonConvert.SerializeObject(e, Newtonsoft.Json.Formatting.None);
                env.Add(js.Length > 30000 ? js[..30000] : js);
            }
    }
    catch (Exception ex) { summary.Add($"  env {map}: {ex.Message}"); }
    await File.WriteAllTextAsync(Path.Combine(outDir, "levels", Path.GetFileNameWithoutExtension(map) + ".env.json"), "[" + string.Join(",\n", env) + "]");
}
// class defaults of every game blueprint (numbers the decompiled code reads: health, damage, speeds)
var cdos = new Dictionary<string, Dictionary<string, string>>();
foreach (var file in provider.Files.Keys.Where(k => k.EndsWith(".uasset", StringComparison.OrdinalIgnoreCase) && IsGame(k)))
{
    try
    {
        foreach (var e in provider.LoadPackage(file).GetExports())
        {
            if (!e.Name.StartsWith("Default__")) continue;
            var d = new Dictionary<string, string>();
            foreach (var pt in e.Properties.Take(80)) { string v; try { v = Val(pt.Tag?.GenericValue, 0); } catch { v = "?"; } d[pt.Name.Text] = v.Length > 200 ? v[..200] : v; }
            // component templates' main numbers (movement speeds, capsule size)
            foreach (var sub in e.Properties)
                if (sub.Tag?.GenericValue is FPackageIndex pi && pi.TryLoad<UObject>(out var so) && so.Outer?.Name.Text == e.Name)
                    foreach (var pt in so.Properties.Take(40)) { string v; try { v = Val(pt.Tag?.GenericValue, 0); } catch { v = "?"; } d[sub.Name.Text + "." + pt.Name.Text] = v.Length > 120 ? v[..120] : v; }
            cdos[file + ":" + e.Name] = d;
        }
    }
    catch { }
}
await File.WriteAllTextAsync(Path.Combine(outDir, "cdo.json"), JsonSerializer.Serialize(cdos, new JsonSerializerOptions { WriteIndented = true }));
summary.Add($"class defaults: {cdos.Count}");
// every animation of the game, as per-bone keyframes converted like the glTF exporter converts bones
// (SwapYZ, centimetres -> metres), so they play on the imported skeletons
int animOk = 0, animAll = 0;
foreach (var file in provider.Files.Keys.Where(k => k.EndsWith(".uasset", StringComparison.OrdinalIgnoreCase) && IsGame(k)))
{
    try
    {
        foreach (var e in provider.LoadPackage(file).GetExports())
        {
            if (e is not CUE4Parse.UE4.Assets.Exports.Animation.UAnimSequence seq) continue;
            animAll++;
            if (seq.Skeleton == null || !seq.Skeleton.TryLoad<CUE4Parse.UE4.Assets.Exports.Animation.USkeleton>(out var sk)) continue;
            var set = CUE4Parse_Conversion.Animations.AnimConverter.ConvertAnims(sk, seq);
            if (set.Sequences.Count == 0) continue;
            var cs = set.Sequences[0];
            var refs = sk.ReferenceSkeleton;
            int frames = Math.Max(1, cs.NumFrames), step = Math.Max(1, (int)Math.Ceiling(frames / 90.0));
            var tracks = new Dictionary<string, object>();
            for (var b = 0; b < refs.FinalRefBoneInfo.Length && b < cs.Tracks.Count; b++)
            {
                var tr = cs.Tracks[b];
                if (tr == null || !tr.HasKeys()) continue;
                var P = new List<float>(); var R = new List<float>(); var S = new List<float>();
                for (var f = 0; f < frames; f += step)
                {
                    var q = refs.FinalRefBonePose[b].Rotation; var pos = refs.FinalRefBonePose[b].Translation; var sc = refs.FinalRefBonePose[b].Scale3D;
                    tr.GetBoneTransform(f, frames, ref q, ref pos, ref sc);
                    var p2 = Gltf.SwapYZ(pos * 0.01f); var q2 = Gltf.SwapYZ(q); var s2 = Gltf.SwapYZ(sc);
                    P.AddRange([p2.X, p2.Y, p2.Z]); R.AddRange([q2.X, q2.Y, q2.Z, q2.W]); S.AddRange([s2.X, s2.Y, s2.Z]);
                }
                tracks[refs.FinalRefBoneInfo[b].Name.Text] = new { p = P, r = R, s = S };
            }
            var o = Path.Combine(outDir, "anims", file[..^7] + ".json");
            Directory.CreateDirectory(Path.GetDirectoryName(o)!);
            await File.WriteAllTextAsync(o, JsonSerializer.Serialize(new { name = seq.Name, fps = cs.FramesPerSecond / step, frames = (frames + step - 1) / step, tracks }));
            animOk++;
        }
    }
    catch (Exception ex) { if (animAll - animOk < 4) summary.Add($"  anim {file}: {ex.Message}"); }
}
summary.Add($"animations exported: {animOk} of {animAll}");
// every sound of the game (for the rebuilt game's audio)
int sndOk = 0, sndAll = 0; var sndFormats = new Dictionary<string, int>();
foreach (var file in provider.Files.Keys.Where(k => k.EndsWith(".uasset", StringComparison.OrdinalIgnoreCase) && IsGame(k)))
{
    try
    {
        foreach (var e in provider.LoadPackage(file).GetExports())
            if (e is CUE4Parse.UE4.Assets.Exports.Sound.USoundWave sw)
            {
                sndAll++;
                CUE4Parse_Conversion.Sounds.SoundDecoder.Decode(sw, true, out var fmt, out var data);
                if (data is null) continue;
                fmt = fmt.ToLowerInvariant(); sndFormats[fmt] = sndFormats.GetValueOrDefault(fmt) + 1;
                var o = Path.Combine(outDir, "sounds", file[..^7] + "." + (fmt is "adpcm" or "pcm" ? "wav" : fmt));
                Directory.CreateDirectory(Path.GetDirectoryName(o)!); await File.WriteAllBytesAsync(o, data); sndOk++;
            }
    }
    catch (Exception ex) { if (sndAll < 3) summary.Add($"  sound {file}: {ex.Message}"); }
}
summary.Add($"sounds exported: {sndOk} of {sndAll} ({string.Join(" ", sndFormats.Select(k => $"{k.Key}={k.Value}"))})");
// every texture of the game as PNG (CUE4Parse decodes Android's ETC1/ETC2; UE Viewer writes those as empty .tga)
var texSession = new ExportSession { MaxDegreeOfParallelism = Environment.ProcessorCount };
int texCount = 0;
foreach (var file in provider.Files.Keys.Where(k => k.EndsWith(".uasset", StringComparison.OrdinalIgnoreCase) && IsGame(k)))
{
    try
    {
        foreach (var e in provider.LoadPackage(file).GetExports())
            if (e is CUE4Parse.UE4.Assets.Exports.Texture.UTexture2D t) { texSession.Add(t); texCount++; }
    }
    catch { }
}
var texResults = await texSession.RunAsync(Path.Combine(outDir, "tex"), new ExportOptions(textureFormat: ETextureFormat.Png));
summary.Add($"textures exported: {texResults.Count(r => r.Success)} of {texCount}");
foreach (var r in texResults.Where(r => !r.Success).Take(5)) summary.Add($"  failed {r.ObjectPath}: {r.Error?.Message}");

// blueprint logic (step X3) as pseudo-C++ with CUE4Parse's own decompiler: reads cooked IoStore packages,
// which KismetKompiler (UAssetAPI, legacy .uasset only) can't
Directory.CreateDirectory(Path.Combine(outDir, "bp"));
int bpCount = 0, bpFail = 0;
foreach (var file in provider.Files.Keys.Where(k => k.EndsWith(".uasset", StringComparison.OrdinalIgnoreCase) && IsGame(k)))
{
    try
    {
        foreach (var e in provider.LoadPackage(file).GetExports())
            if (e is CUE4Parse.UE4.Objects.Engine.UBlueprintGeneratedClass bpc)
            {
                try { await File.WriteAllTextAsync(Path.Combine(outDir, "bp", bpc.Name + ".cpp"), bpc.DecompileBlueprintToPseudo()); bpCount++; }
                catch (Exception ex) { bpFail++; if (bpFail <= 5) summary.Add($"  bp {bpc.Name} failed: {ex.Message}"); }
            }
    }
    catch { }
}
summary.Add($"blueprints decompiled: {bpCount}, failed {bpFail}");
// UMG widget blueprints: the class's WidgetTree (panels, slots with their anchors/offsets, texts, fonts, colours,
// images, buttons) and the button bindings, as the exports' own properties -> <out>/ui/<widget>.json
Directory.CreateDirectory(Path.Combine(outDir, "ui"));
int uiCount = 0;
// timelines (the meth "speedy game" ramp): length and float curve keys -> <out>/timelines.json
var timelines = new Dictionary<string, object>();
foreach (var file in provider.Files.Keys.Where(k => k.EndsWith(".uasset", StringComparison.OrdinalIgnoreCase) && IsGame(k)))
{
    try
    {
        var exps = provider.LoadPackage(file).GetExports().ToList();
        foreach (var t in exps.Where(e => e.ExportType == "TimelineTemplate"))
        {
            var tracks = new List<object>();
            foreach (var ft in t.GetOrDefault<CUE4Parse.UE4.Assets.Objects.FStructFallback[]>("FloatTracks", []))
                if (ft.TryGetValue(out FPackageIndex cp, "CurveFloat") && cp.TryLoad<UObject>(out var curve))
                    tracks.Add(new { name = ft.GetOrDefault<FName>("TrackName").Text, curve = JsonSerializer.Deserialize<object>(Newtonsoft.Json.JsonConvert.SerializeObject(curve.Properties)) });
            timelines[Path.GetFileNameWithoutExtension(file) + ":" + t.Name] = new { length = t.GetOrDefault("TimelineLength", 5f), tracks };
        }
        var cls = exps.FirstOrDefault(e => e.ExportType == "WidgetBlueprintGeneratedClass");
        if (cls == null) continue;
        // only the class's own tree (the cooked package also holds a "WidgetArchetype" copy of it)
        var keep = exps.Where(e => e.ExportType is not ("Function" or "WidgetBlueprintGeneratedClass") && !e.ExportType.EndsWith("Property")
            && e.Name != "WidgetArchetype" && !e.Name.StartsWith("Default__")
            && !IsArchetype(e)).ToList();
        static bool IsArchetype(UObject e) { for (var o = e.Outer; o != null; o = o.Outer) if (o.Name.Text == "WidgetArchetype" || o.Name.Text.StartsWith("WidgetTree_")) return true; return false; }
        keep.Insert(0, cls);
        await File.WriteAllTextAsync(Path.Combine(outDir, "ui", Path.GetFileNameWithoutExtension(file) + ".json"),
            "[\n" + string.Join(",\n", keep.Select(e => Newtonsoft.Json.JsonConvert.SerializeObject(e, Newtonsoft.Json.Formatting.None))) + "\n]");
        uiCount++;
    }
    catch (Exception ex) { summary.Add($"  ui {file}: {ex.Message}"); }
}
await File.WriteAllTextAsync(Path.Combine(outDir, "timelines.json"), JsonSerializer.Serialize(timelines, new JsonSerializerOptions { WriteIndented = true }));
summary.Add($"widgets exported: {uiCount}, timelines: {timelines.Count}");
await File.WriteAllLinesAsync(Path.Combine(outDir, "summary.txt"), summary);
Console.WriteLine(string.Join("\n", summary));

// the exporter writes <out>/meshes/<package path without .uasset>.glb
// Models of a Blueprint actor from its class (and parent classes): SimpleConstructionScript nodes, each a
// component template with a relative transform under its parent node, plus InheritableComponentHandler records.
void BlueprintParts(UObject actor, FTransform actorXf, List<object> placedOut)
{
    var cls = actor.Class?.Object?.Value as CUE4Parse.UE4.Objects.UObject.UStruct;
    // Characters (SpongeBob's AI): the body is the inherited "Mesh" component, set on the class default object
    if (cls is CUE4Parse.UE4.Objects.UObject.UClass uc && uc.ClassDefaultObject != null && uc.ClassDefaultObject.TryLoad<UObject>(out var cdo)
        && cdo.TryGetValue(out CUE4Parse.UE4.Objects.UObject.FPackageIndex meshPtr, "Mesh") && meshPtr.TryLoad<UObject>(out var meshComp))
        Comp(meshComp, Rel(meshComp) * actorXf, "Mesh");
    var depth = 0;
    while (cls != null && depth++ < 6)
    {
        if (cls.TryGetValue(out CUE4Parse.UE4.Objects.UObject.FPackageIndex scsPtr, "SimpleConstructionScript") && scsPtr.TryLoad<UObject>(out var scs))
            foreach (var r in scs.GetOrDefault<CUE4Parse.UE4.Objects.UObject.FPackageIndex[]>("RootNodes", []))
                Node(r, actorXf, true);
        if (cls.TryGetValue(out CUE4Parse.UE4.Objects.UObject.FPackageIndex ichPtr, "InheritableComponentHandler") && ichPtr.TryLoad<UObject>(out var ich))
            foreach (var rec in ich.GetOrDefault<CUE4Parse.UE4.Assets.Objects.FStructFallback[]>("Records", []))
                if (rec.TryGetValue(out CUE4Parse.UE4.Objects.UObject.FPackageIndex tp, "ComponentTemplate") && tp.TryLoad<UObject>(out var tpl))
                    Comp(tpl, Rel(tpl) * actorXf, tpl.Name.Replace("_GEN_VARIABLE", ""));
        cls = cls.SuperStruct?.ResolvedObject?.Object?.Value as CUE4Parse.UE4.Objects.UObject.UStruct;
    }
    void Node(CUE4Parse.UE4.Objects.UObject.FPackageIndex ptr, FTransform parent, bool root)
    {
        if (!ptr.TryLoad<UObject>(out var node)) return;
        var w = parent;
        if (node.TryGetValue(out CUE4Parse.UE4.Objects.UObject.FPackageIndex tp, "ComponentTemplate") && tp.TryLoad<UObject>(out var tpl))
        {
            // a "root" node that hangs under one of the class's native components (a vehicle's mesh, a character's
            // capsule) is not the actor's root: its own relative transform (offset, scale) applies
            var pname = node.GetOrDefault<FName>("ParentComponentOrVariableName").Text;
            var attached = !string.IsNullOrEmpty(pname) && pname != "None";
            w = root && !attached ? parent : Rel(tpl) * parent;
            var nm = node.GetOrDefault<FName>("InternalVariableName").Text;
            Comp(tpl, w, string.IsNullOrEmpty(nm) || nm == "None" ? tpl.Name.Replace("_GEN_VARIABLE", "") : nm);
        }
        foreach (var ch in node.GetOrDefault<CUE4Parse.UE4.Objects.UObject.FPackageIndex[]>("ChildNodes", [])) Node(ch, w, false);
    }
    void Comp(UObject tpl, FTransform w, string name)
    {
        var vis = tpl.GetOrDefault("bVisible", true) && !tpl.GetOrDefault("bHiddenInGame", false);
        object xf = new { pos = V(Gltf.SwapYZ(w.Translation * 0.01f)), rot = Q(Gltf.SwapYZ(w.Rotation)), scale = V(Gltf.SwapYZ(w.Scale3D)) };
        if (tpl.TryGetValue(out CUE4Parse.UE4.Objects.UObject.FPackageIndex smp, "StaticMesh") && smp.TryLoad<UStaticMesh>(out var sm))
        {
            meshes[sm.GetPathName()] = sm;
            placedOut.Add(new { name, actor = actor.Name, visible = vis, mesh = MeshFile(sm), xf,
                mats = Mats(tpl.GetOrDefault<CUE4Parse.UE4.Objects.UObject.FPackageIndex?[]>("OverrideMaterials", []), sm.StaticMaterials.Select(x => x.MaterialInterface).ToArray()) });
        }
        else if ((tpl.TryGetValue(out CUE4Parse.UE4.Objects.UObject.FPackageIndex skp, "SkeletalMesh") || tpl.TryGetValue(out skp, "SkinnedAsset"))
                 && skp.TryLoad<CUE4Parse.UE4.Assets.Exports.SkeletalMesh.USkeletalMesh>(out var skm))
        {
            skels[skm.GetPathName()] = skm;
            placedOut.Add(new { name, actor = actor.Name, visible = vis, skel = true, mesh = MeshFileOf(skm.GetPathName()), xf,
                mats = Mats(tpl.GetOrDefault<CUE4Parse.UE4.Objects.UObject.FPackageIndex?[]>("OverrideMaterials", []), skm.Materials) });
        }
        else if (tpl.ExportType == "BoxComponent")
        {
            var ext = tpl.GetOrDefault("BoxExtent", new FVector(32, 32, 32));
            placedOut.Add(new { name, actor = actor.Name, box = V(Gltf.SwapYZ(ext * 0.01f)), xf, mesh = "" });
        }
        else if (tpl.ExportType == "CameraComponent" || tpl.ExportType == "SpringArmComponent")
            placedOut.Add(new { name, actor = actor.Name, cam = tpl.ExportType, fov = tpl.GetOrDefault("FieldOfView", 90f), arm = tpl.GetOrDefault("TargetArmLength", 0f), xf, mesh = "" });
        else if (tpl.ExportType.Contains("Light"))
            placedOut.Add(new { name, actor = actor.Name, visible = vis, light = tpl.ExportType, xf, mesh = "" });
    }
}
// readable property values: structs (transforms, vectors set on Blueprint variables) spelled out field by field
static string Val(object? v, int depth)
{
    if (v is CUE4Parse.UE4.Assets.Objects.FScriptStruct ss) v = ss.StructType;
    if (v is CUE4Parse.UE4.Assets.Objects.FStructFallback sf && depth < 3)
        return "{" + string.Join("; ", sf.Properties.Select(p => p.Name.Text + "=" + Val(p.Tag?.GenericValue, depth + 1))) + "}";
    return v?.ToString() ?? "";
}
static FTransform Rel(UObject tpl) => tpl is CUE4Parse.UE4.Assets.Exports.Component.USceneComponent sc ? sc.GetRelativeTransform() : FTransform.Identity;
// each material slot: its base colour texture (path of the exported PNG under tex/) and/or base colour
static List<object?> Mats(CUE4Parse.UE4.Objects.UObject.FPackageIndex?[]? over, CUE4Parse.UE4.Objects.UObject.FPackageIndex?[]? defaults)
{
    var res = new List<object?>();
    var n = Math.Max(over?.Length ?? 0, defaults?.Length ?? 0);
    for (var i = 0; i < n; i++)
    {
        var ptr = (over != null && i < over.Length && over[i] != null && !over[i]!.IsNull) ? over[i] : (defaults != null && i < defaults.Length ? defaults[i] : null);
        if (ptr == null || !ptr.TryLoad<CUE4Parse.UE4.Assets.Exports.Material.UMaterialInterface>(out var m)) { res.Add(null); continue; }
        var prm = new CUE4Parse.UE4.Assets.Exports.Material.CMaterialParams2();
        try { m.GetParams(prm, CUE4Parse.UE4.Assets.Exports.Material.EMaterialDepth.AllLayers); } catch { }   // cooked materials keep only their referenced textures
        string? tex = null;
        // prefer the diffuse-named parameters, then any colour-looking texture; never Unreal's own placeholders
        bool Good(CUE4Parse.UE4.Assets.Exports.Texture.UTexture? x) => x != null && !x.GetPathName().StartsWith("Engine/");
        foreach (var nm in CUE4Parse.UE4.Assets.Exports.Material.CMaterialParams2.Diffuse[0].Prepend(CUE4Parse.UE4.Assets.Exports.Material.CMaterialParams2.FallbackDiffuse))
            if (prm.Textures.TryGetValue(nm, out var lo) && lo.TryLoad<CUE4Parse.UE4.Assets.Exports.Texture.UTexture>(out var tt) && Good(tt)) { tex = tt.GetPathName(); break; }
        if (tex == null)
            foreach (var kv in prm.Textures)
                if (!System.Text.RegularExpressions.Regex.IsMatch(kv.Key, CUE4Parse.UE4.Assets.Exports.Material.CMaterialParams2.RegexNormals + "|" + CUE4Parse.UE4.Assets.Exports.Material.CMaterialParams2.RegexSpecularMasks, System.Text.RegularExpressions.RegexOptions.IgnoreCase)
                    && kv.Value.TryLoad<CUE4Parse.UE4.Assets.Exports.Texture.UTexture>(out var t2) && Good(t2)
                    && !System.Text.RegularExpressions.Regex.IsMatch(t2.Name, CUE4Parse.UE4.Assets.Exports.Material.CMaterialParams2.RegexNormals, System.Text.RegularExpressions.RegexOptions.IgnoreCase)) { tex = t2.GetPathName(); break; }
        if (tex == null)
        {
            // cooked materials often keep their textures only in the referenced-texture list (of the instance or its parent)
            var refs = new List<CUE4Parse.UE4.Objects.UObject.FPackageIndex>();
            for (UObject? mm = m; mm != null && refs.Count == 0; mm = mm.GetOrDefault<FPackageIndex?>("Parent") is { } pp && pp.TryLoad<UObject>(out var po) ? po : null)
            {
                foreach (var key in new[] { "ReferencedTextures", "CachedReferencedTextures" })
                    if (mm.TryGetValue(out CUE4Parse.UE4.Objects.UObject.FPackageIndex[] arr, key)) refs.AddRange(arr);
                try { if (mm.TryGetValue(out CUE4Parse.UE4.Assets.Objects.FStructFallback ced, "CachedExpressionData") && ced.TryGetValue(out CUE4Parse.UE4.Objects.UObject.FPackageIndex[] arr2, "ReferencedTextures")) refs.AddRange(arr2); } catch { }
            }
            foreach (var r in refs)
                if (r.TryLoad<CUE4Parse.UE4.Assets.Exports.Texture.UTexture>(out var t3) && Good(t3)
                    && !System.Text.RegularExpressions.Regex.IsMatch(t3.Name, CUE4Parse.UE4.Assets.Exports.Material.CMaterialParams2.RegexNormals + "|_n$|_nrm|normal|rough|_ao|_disp|height|spec|metal", System.Text.RegularExpressions.RegexOptions.IgnoreCase)) { tex = t3.GetPathName(); break; }
        }
        float[]? col = null;
        if (prm.TryGetLinearColor(out var c, "Color", "BaseColor", "Base Color", "Diffuse", "Base Colour", "Tint", "DiffuseColor")) col = [c.R, c.G, c.B];
        // colour parameters under other spellings ("Base color"): the instance's own values, then the parent
        // material's cached parameter defaults
        var colRx = new System.Text.RegularExpressions.Regex("colou?r|tint|diffuse|albedo", System.Text.RegularExpressions.RegexOptions.IgnoreCase);
        for (UObject? mm = m; col == null && mm != null; mm = mm.GetOrDefault<FPackageIndex?>("Parent") is { } pp && pp.TryLoad<UObject>(out var po) ? po : null)
        {
            try
            {
                foreach (var vp in mm.GetOrDefault<CUE4Parse.UE4.Assets.Objects.FStructFallback[]>("VectorParameterValues", []))
                {
                    var pn = vp.GetOrDefault<CUE4Parse.UE4.Assets.Objects.FStructFallback>("ParameterInfo")?.GetOrDefault<FName>("Name").Text ?? "";
                    if (colRx.IsMatch(pn) && vp.TryGetValue(out FLinearColor lc, "ParameterValue")) { col = [lc.R, lc.G, lc.B]; break; }
                }
                if (col == null && mm.TryGetValue(out CUE4Parse.UE4.Assets.Objects.FStructFallback ced2, "CachedExpressionData")
                    && ced2.TryGetValue(out CUE4Parse.UE4.Assets.Objects.FStructFallback pars, "Parameters")
                    && pars.TryGetValue(out FLinearColor[] vv, "VectorValues"))
                {
                    // Entries[1] lists the vector parameters, in the order of VectorValues
                    var ents = pars.Properties.Where(p => p.Name.Text == "Entries").Select(p => p.Tag?.GenericValue).ToList();
                    if (ents.Count > 1 && (ents[1] is CUE4Parse.UE4.Assets.Objects.FScriptStruct es ? es.StructType : ents[1]) is CUE4Parse.UE4.Assets.Objects.FStructFallback e1
                        && e1.TryGetValue(out CUE4Parse.UE4.Assets.Objects.FStructFallback[] infos, "ParameterInfos"))
                        for (var vi = 0; vi < infos.Length && vi < vv.Length; vi++)
                            if (colRx.IsMatch(infos[vi].GetOrDefault<FName>("Name").Text)) { col = [vv[vi].R, vv[vi].G, vv[vi].B]; break; }
                }
            }
            catch { }
        }
        res.Add(new { name = m.Name, tex = tex?.Split('.')[0], col });
    }
    return res;
}
static string MeshFile(UStaticMesh m) => MeshFileOf(m.GetPathName());
static string MeshFileOf(string objectPath) => objectPath.Split('.')[0] + ".glb";
static float[] V(FVector v) => [v.X, v.Y, v.Z];
static float[] Q(FQuat q) => [q.X, q.Y, q.Z, q.W];
