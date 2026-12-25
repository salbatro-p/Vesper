extends SceneTree
const V=preload("res://scripts/vault.gd")
const Preview=preload("res://scripts/vault_preview.gd")
func _initialize()->void:
 var count=0
 for i in range(18,24):
  var item=V.ITEMS[i];var node=Node3D.new();node.name=String(item.id)
  Preview.design(node,i)
  var doc=GLTFDocument.new();var state=GLTFState.new()
  var err=doc.append_from_scene(node,state)
  if err==OK:err=doc.write_to_filesystem(state,"res://qa/p12a/device-layout/"+item.id+".glb")
  node.free();print("NATIVE_DEVICE_EXPORT ",item.id," result=",err)
  if err==OK:count+=1
 print("P12A_DEVICE_EXPORT ",count,"/6")
 quit(6-count)
