@tool
extends EditorScenePostImport

func _post_import(scene):
 # Godot fills missing tracks with a single rest key from the other NLA clips.
 # Keep only authored channels so the knock and shelf grab can play over a gait.
 var player=scene.get_node("AnimationPlayer")
 for title in ["Knock_Door","Grab_Shelf_Item","Grab_Floor_Item"]:
  var clip=player.get_animation(title)
  for i in range(clip.get_track_count()-1,-1,-1):
   if clip.track_get_key_count(i)==1:
    clip.remove_track(i)
 return scene
