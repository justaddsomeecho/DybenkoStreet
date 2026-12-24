extends RefCounted
# Ground contacts are world-space sole placements. Body, ankle and camera
# interpolation all use the same pair of physics ticks.
const HALF_WIDTH=.108
# Lower convex hull of each MP2 tread in ankle space (z, y), toe to heel.
const SOLE=.111688
const DROP=.106688
const HEEL=.11665
const TOE=-.21147
const PROFILES=[
 [Vector2(-.211471,-.092284),Vector2(-.208297,-.093138),Vector2(-.148236,-.101439),
  Vector2(-.099277,-.106566),Vector2(-.082334,-.106688),Vector2(.110926,-.104979),Vector2(.116653,-.104857)],
 [Vector2(-.216354,-.089720),Vector2(-.213184,-.090575),Vector2(-.153010,-.098753),
  Vector2(-.104069,-.103880),Vector2(-.087064,-.104002),Vector2(.106140,-.102049),Vector2(.111890,-.101805)]]
var ground:Callable
var body_y=0.
var previous_y=0.
var anchor=[Vector3.ZERO,Vector3.ZERO]
var heading=[0.,0.]
var ankles=[Transform3D.IDENTITY,Transform3D.IDENTITY]
var previous=ankles.duplicate()
var support=0
var fraction=0.
var active=false
var phase=0.
var root_position=Vector3.ZERO
var takeoff=Vector3.ZERO
var takeoff_yaw=0.
var target=Vector3.ZERO
var target_yaw=0.
var lift=0.
var push=0.
var contact_roll=0.
var turn=0.
var speed=0.
var lateral=0.
var forward=1.
var planted=-1
var last_heading=0.
var settle=false
var starting=true
var stopped=true

static func swing_ease(t:float)->float:
 # Ease out of toe-off and into heel strike. Keep the centre of the swing
 # close to constant speed so a run doesn't flick the ankle ahead.
 const RAMP=.24
 var x=minf(t,1.-t)
 var y=(x*x/(2.*RAMP) if x<RAMP else x-.5*RAMP)/(1.-RAMP)
 return y if t<.5 else 1.-y

static func ankle(i:int,sole:Vector3,yaw:float,roll:float,height:float)->Transform3D:
 # Unroll the tread along the ground. As the contact moves to the next
 # edge, its length is the distance between successive rolling pivots.
 var profile=PROFILES[i]
 var swivel=Basis(Vector3.UP,yaw)
 var bottom=INF
 var offset=0.
 var along=profile[0].x
 var previous=profile[0]
 for p in profile:
  along+=previous.distance_to(p)
  previous=p
  var point=p.rotated(-roll)
  if point.y<bottom:
   bottom=point.y
   offset=along-point.x
 var origin=sole+swivel*Vector3(0,SOLE-DROP+height-bottom,offset)
 return Transform3D(swivel*Basis(Vector3.RIGHT,roll),origin)

func terrain(point:Vector3,yaw:float)->Vector3:
 if not ground.is_valid():return point
 var axis=Vector3.BACK.rotated(Vector3.UP,yaw)
 # Sample the heel, instep, toe and both sides of the ball. A narrow
 # kerb can be entirely between the ankle axis and the end of the shoe.
 var level=ground.call(point)
 var lateral_axis=Vector3(axis.z,0,-axis.x)*.048
 for offset in [TOE+.008,-.15,-.098,-.047,HEEL-.01]:
  level=maxf(level,ground.call(point+axis*offset))
 for step in [-1,1]:
  level=maxf(level,ground.call(point+axis*(-.145)+lateral_axis*step))
  level=maxf(level,ground.call(point+axis*.022+lateral_axis*step))
 point.y=level-(SOLE-DROP)
 return point

func reset(p:Vector3,yaw:float):
 root_position=p
 last_heading=yaw
 support=0
 fraction=0.
 phase=0.
 turn=0.
 speed=0.
 push=0.
 contact_roll=0.
 active=false
 stopped=true
 planted=-1
 for i in 2:
  var s=i*2-1
  heading[i]=yaw-s*.065
  anchor[i]=terrain(rest_point(i,p,yaw),heading[i])
  ankles[i]=ankle(i,anchor[i],heading[i],0.,0.)
  previous[i]=ankles[i]

 body_y=anchor[support].y
 previous_y=body_y

func rest_point(i:int,p:Vector3,yaw:float)->Vector3:
 return p+Vector3((i*2-1)*HALF_WIDTH,0,0).rotated(Vector3.UP,yaw)

func tick(dt:float,p:Vector3,yaw:float,velocity:Vector3):
 previous_y=body_y
 advance(dt,p,yaw,velocity)
 # Crouch before stepping down. Wait until the leading foot takes weight
 # to push up, and limit vertical speed on the steep side of a snowbank.
 var level=anchor[support].y
 if active and target.y<level:level=lerpf(level,target.y,smoothstep(.15,.80,fraction))
 body_y=move_toward(body_y,lerpf(body_y,level,1.-exp(-dt*15.)),dt*1.28)

func advance(dt:float,p:Vector3,yaw:float,velocity:Vector3):
 planted=-1
 if p.distance_to(root_position)>.6:
  reset(p,yaw)
  return
 for i in 2:previous[i]=ankles[i]
 var angular=angle_difference(last_heading,yaw)/dt
 last_heading=yaw
 root_position=p
 turn=lerpf(turn,clampf(angular/4.7,-1.,1.),1.-exp(-dt*12.))
 var v=Vector3(velocity.x,0,velocity.z)
 var pace=v.length()
 speed=lerpf(speed,pace,1.-exp(-dt*12.))
 var local=v.rotated(Vector3.UP,-yaw)
 var moving=pace>.055 or absf(angular)>.72
 var swing=1-support
 if not active:
  # Recover the trailing boot on stops. Small changes of gaze alone must
  # never set a stationary character marching in place.
  var delta=anchor[swing]-rest_point(swing,p,yaw)
  var error=Vector2(delta.x,delta.z).length()
  var misaligned=absf(angle_difference(heading[swing],yaw))>.42
  if not moving and error<.049 and not misaligned:
   stopped=true
   push=0.
   contact_roll=0.
   for i in 2:ankles[i]=ankle(i,anchor[i],heading[i],0.,0.)
   return
  settle=not moving
  starting=stopped
  stopped=false
  active=true
  takeoff=anchor[swing]
  takeoff_yaw=heading[swing]
  target=takeoff
  target_yaw=takeoff_yaw
  lift=0.
  fraction=0.
 var side=swing*2-1
 if pace>.04:
  forward=-local.z/pace
  lateral=local.x/pace
 var lateral_move=absf(lateral) if pace>.04 else 0.
 # Quicker, shorter side steps prevent the boots crossing during a strafe.
 var duration=lerpf(.525,.365,smoothstep(.15,1.94,pace))
 duration-=.085*smoothstep(1.94,2.7,pace)
 duration=lerpf(duration,.31,lateral_move)
 if absf(angular)>.7:duration=minf(duration,lerpf(.4,.212,absf(turn)))
 if not moving:duration=.26
 var lead_time=duration*.48
 if starting:duration=minf(duration,.256)
 var increment=minf(1.-fraction,dt/duration)
 fraction+=increment
 var u=fraction
 var stride=clampf(pace/1.94,0.,1.24)
 var change=absf(turn)
 lift=maxf(lift,maxf(stride,.36*change))
 var prediction=duration*(1.-u)+lead_time
 var heading_ahead=yaw+clampf(angular*prediction*.54,-.58,.58)
 var width=HALF_WIDTH+.145*lateral_move*minf(1.,pace/.9)
 var destination=p+v*prediction+Vector3(side*width,0,0).rotated(Vector3.UP,heading_ahead)
 var relative=(destination-anchor[support]).rotated(Vector3.UP,-yaw)
 relative.x=side*maxf(.157,side*relative.x)
 destination=anchor[support]+relative.rotated(Vector3.UP,yaw)
 var response=1. if u<.24 else 1.-exp(-dt*28.)
 target_yaw=lerp_angle(target_yaw,heading_ahead-side*.065-.14*lateral,response)
 target=target.lerp(terrain(destination,target_yaw),response)
 var sweep=swing_ease(u)
 var arc=sin(PI*u)
 var place=takeoff.lerp(target,sweep)
 place+=Vector3(side*.023*arc,0.,0.).rotated(Vector3.UP,yaw)
 # A sudden turn can swing the new line of travel through the standing
 # boot. Route the unloaded foot around it, then keep the corrected plant.
 var between=(place-anchor[support]).rotated(Vector3.UP,-yaw)
 var clearance=lerpf(.18,.064,smoothstep(.18,.58,absf(between.z)))
 if side*between.x<clearance:
  between.x=side*clearance
  place=anchor[support]+between.rotated(Vector3.UP,yaw)
 var yaw_swing=lerp_angle(takeoff_yaw,target_yaw,sweep)
 if ground.is_valid():
  # Land at the final adjusted placement, including the offset on a turn.
  var level=terrain(place,yaw_swing).y
  place.y=maxf(level,lerpf(place.y,level,smoothstep(.79,1.,u)))
 var amplitude=minf(1.,stride)*forward
 var heel=.208*amplitude
 var toe=-.39*amplitude
 var roll=lerpf(push,-.205*amplitude,smoothstep(0.,.39,u))
 roll=lerpf(roll,heel,smoothstep(.41,.938,u))
 var h=arc*arc*(.029+.068*lift)*(1.12-.24*u)
 # Give the unloaded knee more clearance as the Run clip takes over.
 h+=.023*arc*arc*smoothstep(1.94,2.7,pace)
 var foot_roll=contact_roll*(1.-smoothstep(.0,.27,u))+toe*smoothstep(.66,1.,u)
 if settle:foot_roll=0.
 # When reversing against a wall, finish the turn on the ball of the
 # planted foot instead of twisting the knee through a full half-turn.
 var twist=angle_difference(yaw,heading[support])
 if absf(twist)>.48:
  heading[support]=yaw+clampf(twist,-.48,.48)
 ankles[support]=ankle(support,anchor[support],heading[support],foot_roll,0.)
 ankles[swing]=ankle(swing,place,yaw_swing,roll,h)
 phase+=increment*PI
 if fraction>=1.:
  anchor[swing]=place
  heading[swing]=target_yaw
  support=swing
  active=false
  push=foot_roll
  contact_roll=heel
  if takeoff.distance_to(place)>.06:planted=support

func sample(actor:Node3D,alpha:float)->Array:
 var inv=actor.global_transform.affine_inverse()
 return [inv*previous[0].interpolate_with(ankles[0],alpha),
         inv*previous[1].interpolate_with(ankles[1],alpha)]
