@tool
extends EditorScenePostImport

func _post_import(scene):
 # Godot fills missing tracks with a single rest key from the other NLA clips.
 # Leave the walking pose under the knock, including the hips and lower spine.
 var knock=scene.get_node("AnimationPlayer").get_animation("Knock_Door")
 for i in range(knock.get_track_count()-1,-1,-1):
  if knock.track_get_key_count(i)==1:
   knock.remove_track(i)
 return scene
