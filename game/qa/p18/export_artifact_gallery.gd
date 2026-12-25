extends SceneTree
const V=preload("res://scripts/vault_preview.gd")
func _initialize():call_deferred("run")
func run():
 var scene=Node3D.new()
 scene.name="NativeNewVaultArtefacts"
 for i in range(12):
  var n=Node3D.new();n.name="Artifact_%02d"%(i+24);n.position=Vector3((i%4)*3.5,1.,floori(float(i)/4.)*3.7);scene.add_child(n);V.design(n,i+24)
 var state=GLTFState.new();var doc=GLTFDocument.new();var err=doc.append_from_scene(scene,state)
 if err==OK:err=doc.write_to_filesystem(state,OS.get_environment("VESPER_ARTIFACT_GLB"))
 print("P18_ARTIFACT_EXPORT ",err);scene.free();quit(err)
