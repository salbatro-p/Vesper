extends SceneTree
const Map=preload("res://scripts/frontier_map.gd")
func _initialize()->void:
    var samples=[]
    for x in range(76,557,8):
        for z in range(0,297,8):samples.append([x,z,Map.height(float(x),float(z))])
    var f=FileAccess.open(OS.get_environment("VESPER_SAMPLE_OUT"),FileAccess.WRITE);f.store_string(JSON.stringify(samples));f.close()
    print("SAMPLED ",samples.size()," old native heights");quit()
