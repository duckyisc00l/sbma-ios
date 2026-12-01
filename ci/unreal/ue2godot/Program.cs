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
        var withMeshes = placed.Select(x => JsonSerializer.SerializeToNode(x)!["actor"]?.ToString() ?? "").ToHashSet();
        foreach (var ptr in lvl!.Actors)
        {
            if (ptr == null || !ptr.TryLoad<UObject>(out var a)) continue;
            var t = FTransform.Identity;
            if (a.GetOrDefault<CUE4Parse.UE4.Objects.UObject.FPackageIndex?>("RootComponent") is { } rc && rc.TryLoad<CUE4Parse.UE4.Assets.Exports.Component.USceneComponent>(out var sc))
                try { t = sc.GetAbsoluteTransform(); } catch { t = sc.GetRelativeTransform(); }
            var props = new Dictionary<string, string>();
            foreach (var pt in a.Properties.Take(60))
            {
                var name = pt.Name.Text;
                if (name is "RootComponent" or "BlueprintCreatedComponents" or "InstanceComponents" or "ActorLabel" or "LandscapeComponents" or "CollisionComponents") continue;
                string v; try { v = pt.Tag?.GenericValue?.ToString() ?? ""; } catch { v = "?"; }
                if (v.Length > 300) v = v[..300];
                props[name] = v;
            }
            // Blueprint actors (pickups, doors, SpongeBob, the player): their models come from the class's
            // construction script (SCS) and inherited-component overrides, not from the level itself
            if ((a.Class?.GetPathName() ?? "").StartsWith("SpongeMassacre/Content") && !withMeshes.Contains(a.Name))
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
        // BSP brush geometry (walls, floors and ceilings built in the level editor): rebuild it as triangles,
        // one list per material, in the same axes and units as the meshes
        try
        {
            if (lvl.Model?.TryLoad<CUE4Parse.UE4.Objects.Engine.UModel>(out var model) == true && model.Nodes != null)
            {
                var groups = new Dictionary<int, (List<float> p, List<float> uv, List<float> n)>();
                var vb = model.VertexBuffer?.Vertices;
                int polys = 0;
                foreach (var node in model.Nodes)
                {
                    if (node.NumVertices < 3 || node.iSurf < 0 || node.iSurf >= model.Surfs.Length) continue;
                    var surf = model.Surfs[node.iSurf];
                    if (!groups.TryGetValue(node.iSurf < 0 ? -1 : MatKey(surf.Material), out var g)) groups[MatKey(surf.Material)] = g = (new List<float>(), new List<float>(), new List<float>());
                    var pts = new List<FVector>(); var uvs = new List<(float, float)>();
                    var nrm = surf.vNormal >= 0 && surf.vNormal < model.Vectors.Length ? model.Vectors[surf.vNormal] : FVector.UpVector;
                    for (var i = 0; i < node.NumVertices; i++)
                    {
                        var pv = model.Points[model.Verts[node.iVertPool + i].pVertex];
                        pts.Add(pv);
                        if (vb != null && node.iVertexIndex + i < vb.Length) { var tc = vb[node.iVertexIndex + i].TexCoord; uvs.Add((tc.X, tc.Y)); }
                        else
                        {
                            var b = model.Points[surf.pBase];
                            uvs.Add((((pv - b) | model.Vectors[surf.vTextureU]) / 128f, ((pv - b) | model.Vectors[surf.vTextureV]) / 128f));
                        }
                    }
                    for (var i = 1; i + 1 < pts.Count; i++)   // triangle fan
                        foreach (var k in new[] { 0, i, i + 1 })
                        {
                            var q = Gltf.SwapYZ(pts[k] * 0.01f); g.p.AddRange([q.X, q.Y, q.Z]);
                            g.uv.AddRange([uvs[k].Item1, uvs[k].Item2]);
                            var nn = Gltf.SwapYZ(nrm); g.n.AddRange([nn.X, nn.Y, nn.Z]);
                        }
                    polys++;
                }
                var outGroups = new List<object>();
                foreach (var (mk, g) in groups)
                    outGroups.Add(new { mat = bspMats.GetValueOrDefault(mk), p = g.p, uv = g.uv, n = g.n });
                bspByMap[key] = outGroups;
                summary.Add($"  BSP {Path.GetFileName(key)}: {polys} polygons, {groups.Count} materials, vertex buffer {(vb != null ? vb.Length : 0)}");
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
    var fixedMeshes = lo.placed.Select(o => { var d = JsonSerializer.SerializeToNode(o)!.AsObject(); var m = (string)d["mesh"]!; if (written.TryGetValue(m, out var w)) d["mesh"] = w; return d; }).ToList();
    await File.WriteAllTextAsync(Path.Combine(outDir, "levels", Path.GetFileNameWithoutExtension(map) + ".json"),
        JsonSerializer.Serialize(new { map, actors = lo.actors, cells = lo.cells, meshes = fixedMeshes, lights = lo.lights, objects = actorLists.GetValueOrDefault(map) ?? new List<object>(), boxes = boxesByMap.GetValueOrDefault(map) ?? new List<object>(), bsp = bspByMap.GetValueOrDefault(map) ?? new List<object>(), landscapes = landscapePlaced.Where(x => JsonSerializer.SerializeToNode(x)!.AsObject()["map"]!.ToString() == map).ToList() }, new JsonSerializerOptions { WriteIndented = true }));
    summary.Add($"level {map}: {lo.actors} actors in {lo.cells} World Partition cells + main, {lo.placed.Count} placed meshes, {lo.lights.Count} lights");
}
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
await File.WriteAllLinesAsync(Path.Combine(outDir, "summary.txt"), summary);
Console.WriteLine(string.Join("\n", summary));

// the exporter writes <out>/meshes/<package path without .uasset>.glb
// Models of a Blueprint actor from its class (and parent classes): SimpleConstructionScript nodes, each a
// component template with a relative transform under its parent node, plus InheritableComponentHandler records.
void BlueprintParts(UObject actor, FTransform actorXf, List<object> placedOut)
{
    var cls = actor.Class?.Object?.Value as CUE4Parse.UE4.Objects.UObject.UStruct;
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
            w = root ? parent : Rel(tpl) * parent;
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
        else if (tpl.ExportType.Contains("Light"))
            placedOut.Add(new { name, actor = actor.Name, visible = vis, light = tpl.ExportType, xf, mesh = "" });
    }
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
        float[]? col = null;
        if (prm.TryGetLinearColor(out var c, "Color", "BaseColor", "Base Color", "Diffuse", "Base Colour", "Tint", "DiffuseColor")) col = [c.R, c.G, c.B];
        res.Add(new { name = m.Name, tex = tex?.Split('.')[0], col });
    }
    return res;
}
static string MeshFile(UStaticMesh m) => MeshFileOf(m.GetPathName());
static string MeshFileOf(string objectPath) => objectPath.Split('.')[0] + ".glb";
static float[] V(FVector v) => [v.X, v.Y, v.Z];
static float[] Q(FQuat q) => [q.X, q.Y, q.Z, q.W];
