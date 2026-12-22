extends Node3D
# The film's IK and the walking cycle both animate these same local pivots.
# Bind the lowered-arm rest mesh exported from Ment.blend to their transforms.
const MODEL=preload("res://art/ment.res")
var trunk=Node3D.new()
var head=Node3D.new()
var skirt=Node3D.new()
var legs=[]
var arms=[]
var skeleton=Skeleton3D.new()
var body=MeshInstance3D.new()
var joints=[]
var bind_pose=Skin.new()
# Bone order for each glove matches digit() in tools/ment.py.
var hands=[]
const WRIST=Vector3(0,.076,0)
const RELAXED=Vector3(.19,.28,.16)

func palm_rest(i):
 return Vector3((1-2*i)*.024,-.345,-.006)

func node(parent,pos,title):
 var pivot=Node3D.new()
 parent.add_child(pivot)
 pivot.name=title
 pivot.position=pos
 return pivot

func make(mat):
 add_child(trunk)
 trunk.name="Spine"
 trunk.position.y=1.02
 trunk.add_child(head)
 head.position=Vector3(0,.572,-.067)
 head.name="Head"
 add_child(skirt)
 skirt.name="Hem"
 skirt.position.y=1.02
 joints=[trunk,head,skirt]
 for s in [-1,1]:
  var shoulder=node(trunk,Vector3(.219*s,.451,0),"Shoulder")
  var elbow=node(shoulder,Vector3(.062*s,-.308,.017),"Elbow")
  arms.append([shoulder,elbow])
  var thigh=node(self,Vector3(.109*s,.91,0),"Hip")
  var knee=node(thigh,Vector3(0,-.418,0),"Knee")
  var foot=node(knee,Vector3(0,-.405,0),"Boot")
  legs.append([thigh,knee,foot])
  joints.append_array([shoulder,elbow,thigh,knee,foot])
 for i in 2:
  var s=2*i-1
  var palm=node(arms[i][1],palm_rest(i),"Palm")
  var knuckle=node(palm,Vector3(0,-.026,0),"Knuckle")
  var middle=node(knuckle,Vector3(0,-.039,0),"Middle")
  var tip=node(middle,Vector3(0,-.031,0),"Tip")
  var thumb=node(palm,Vector3(-s*.010,.022,-.025),"Thumb")
  var pad=node(thumb,Vector3(0,-.050,0),"Pad")
  hands.append([palm,knuckle,middle,tip,thumb,pad])
  joints.append_array(hands[i])
 skeleton.name="OfficerRig"
 add_child(skeleton)
 var names=["Spine","Head","Hem","ShoulderL","ElbowL","HipL","KneeL","BootL",
            "ShoulderR","ElbowR","HipR","KneeR","BootR",
            "PalmL","KnuckleL","MiddleL","TipL","ThumbL","PadL",
            "PalmR","KnuckleR","MiddleR","TipR","ThumbR","PadR"]
 for i in joints.size():
  var pivot=joints[i]
  skeleton.add_bone(names[i])
  skeleton.set_bone_parent(i,joints.find(pivot.get_parent()))
  skeleton.set_bone_rest(i,pivot.transform)
  bind_pose.add_bind(i,pivot.global_transform.affine_inverse()*global_transform)
 sync_skin()
 body.name="Ment"
 body.mesh=MODEL
 body.skin=bind_pose
 body.skeleton=NodePath("..")
 body.material_override=mat
 body.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 skeleton.add_child(body)

func curl(i,angles):
 for j in 3:
  hands[i][1+j].rotation.z=(1-2*i)*angles[j]

func current_curl(i):
 var h=hands[i]
 return (1-2*i)*Vector3(h[1].rotation.z,h[2].rotation.z,h[3].rotation.z)

func free_hands(phase,amount,t):
 for i in 2:
  var s=2*i-1
  var hand=hands[i]
  # Analytic shoulder velocity keeps skips and offline renders deterministic.
  # Rotate around the cuff, compensating the palm origin on every sample.
  var swing=phase+i*PI
  var velocity=.30*amount*sin(swing-.18)*(4.56*1.94*amount)
  var breath=sin(t*2.7-.38+i*.32)
  var lag=-.036*velocity
  var tilt=Basis.from_euler(Vector3(lag+.019*breath,0.,s*.012*sin(t*1.8+i)))
  hand[0].transform=Transform3D(tilt,palm_rest(i)+WRIST-tilt*WRIST)
  var flex=.019*breath+.042*amount*cos(swing-.63)
  curl(i,RELAXED+Vector3(.58,.94,.76)*flex)
  hand[4].rotation=Vector3(.39,0,-s*.34)
  hand[5].rotation=Vector3(-.43,0,-s*.25)

func oppose(i,first,second,weight=1.):
 # Bend both thumb joints in the palm's coordinate system.
 var hand=hands[i]
 var base=Basis(Quaternion(Vector3.DOWN,first.normalized()))
 var end=Basis(Quaternion(Vector3.DOWN,second.normalized()))
 hand[4].basis=hand[4].basis.slerp(base,weight)
 hand[5].basis=hand[5].basis.slerp(base.inverse()*end,weight)

func grasp_light(frame):
 hands[0][0].global_transform=frame
 curl(0,Vector3(1.222,.590,.638))
 oppose(0,Vector3(.038,.032,.004),Vector3(.033,-.030,.002))

func grasp_file(i,frame,bend,weight):
 var s=2*i-1
 var palm=hands[i][0]
 # Rotate about the solved wrist so that the glove stays inside the sleeve.
 var wrist=palm.to_global(WRIST)
 palm.global_basis=palm.global_basis.orthonormalized().slerp(frame.basis,weight)
 palm.global_position=wrist-palm.global_basis*WRIST
 curl(i,current_curl(i).lerp(Vector3(.17,-.09,-.065),weight))
 var first=Vector3(-s*.040,-.026,.017).lerp(Vector3(-s*.049,-.009,.003),bend)
 var second=Vector3(-s*.013,-.020,.040).lerp(Vector3(s*.0175,-.043,.010),smoothstep(.2,.82,bend))
 # Keep the thumb pad on the cover while the fingertips roll under its edge.
 var pinch=smoothstep(.37,.58,bend)*(1.-smoothstep(.62,.79,bend))
 second+=Vector3(s*.004,0,.003)*pinch
 oppose(i,first,second,weight)

# Copy local transforms after the director has applied the final hand and head IK.
func sync_skin():
 for i in joints.size():
  skeleton.set_bone_pose(i,joints[i].transform)

func pose(phase,amount,t,travel_dir=Vector3.FORWARD):
 var breath=.003*sin(t*2.7)
 var sway=.019*amount*sin(phase)
 var bob=-.039*amount*(.5+.5*cos(phase*2.))
 trunk.position=Vector3(sway,1.02+breath+bob,0)
 # Brace the shoulders against the cold. The coat hem trails the hips.
 trunk.rotation=Vector3(-.061-.092*amount,.129*amount*cos(phase-.22)+.013*sin(t),-sway*1.81)
 head.rotation=Vector3(.023+.021*sin(t*1.7)+.018*amount*sin(phase*2),-.65*trunk.rotation.y+.125*sin(t*.71),sway)
 skirt.position=Vector3(.014*amount*sin(phase-.43),1.02+bob,.018*amount)
 skirt.rotation=Vector3(.031+amount*(.077-.019*cos(phase*2.-.5)),-.125*amount*cos(phase-.49),-.6*sway)
 for i in range(2):
  var s=i*2-1
  var a=phase+i*PI
  var stride=cos(a)*amount
  var lift=max(0.,-sin(a))*amount
  # Track the supporting sole along the ground, then flex the
  # knee to clear the snow during the swing.
  var fraction=fposmod(a,TAU)/PI
  var travel=1.-2.*fraction if fraction<1. else -cos((fraction-1.)*PI)
  # Project the stride into the local plane when aiming across the path.
  # Shorten the crossing step so the boots stay on their own side.
  var reach=.315*travel*amount
  var lateral=clampf(reach*travel_dir.x,-.075,.075)
  reach*=-travel_dir.z
  var heel=pow(max(0.,stride),7.)
  var toe=pow(max(0.,-stride),6.)
  var roll=.245*heel-.4*toe-.135*lift
  var rise=.086+.107*lift+.022*heel+.071*toe
  var down=.904+bob-rise
  var side_angle=atan2(lateral,down)
  down=sqrt(down*down+lateral*lateral)
  var knee=acos(clampf((reach*reach+down*down-.418*.418-.405*.405)/(2.*.418*.405),-.99,.999))
  var hip=atan2(reach,down)+atan2(.405*sin(knee),.418+.405*cos(knee))
  legs[i][0].position=Vector3(.109*s+sway*.62,.904+bob,0)
  legs[i][0].basis=Basis(Vector3.BACK,side_angle)*Basis(Vector3.RIGHT,hip)
  legs[i][1].rotation.x=-knee
  legs[i][2].basis=Basis(Vector3.RIGHT,knee-hip)*Basis(Vector3.BACK,-side_angle)*Basis(Vector3.RIGHT,roll*-travel_dir.z)
  var swing=amount*cos(a-.18)
  arms[i][0].rotation=Vector3(-.131-swing*.30,.06*s,s*(.064+.029*sin(t*1.8)+.052*lift))
  arms[i][1].rotation=Vector3(.32+amount*.19-.098*amount*cos(a-.48),0.,0.)
 free_hands(phase,amount,t)
