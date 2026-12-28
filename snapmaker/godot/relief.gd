extends RefCounted
## Slicers supply a rendered thumbnail, not a 3D model. Turn its silhouette
## into a small layered relief. Never read the print instructions or infer a
## toolpath. Keep the original thumbnail for the phone's full-size preview.
const ROWS=56
const SIDES=16
static var cache:Dictionary={}
var vertices:=PackedVector3Array()
var normals:=PackedVector3Array()
var coords:=PackedVector2Array()
var levels:=PackedVector2Array()
var indices:=PackedInt32Array()

static func model(path:String,source:Texture2D)->ArrayMesh:
    if not cache.has(path):
        if cache.size()>=8:cache.erase(cache.keys().front())
        cache[path]=new()._generate(source.get_image())
    return cache[path]

func _generate(image:Image)->ArrayMesh:
    var aspect:=image.get_size().aspect()
    image.clear_mipmaps()
    image.resize(ROWS,ROWS,Image.INTERPOLATE_BILINEAR)
    var corner:=image.get_pixel(0,0)
    var plain:=corner.a>.96 and corner.is_equal_approx(image.get_pixel(ROWS-1,0)) and corner.is_equal_approx(image.get_pixel(0,ROWS-1))
    var rows:=[]
    var x0:=ROWS
    var x1:=0
    var y0:=ROWS
    var y1:=0
    for y in ROWS:
        var left:=-1
        for x in ROWS+1:
            var pixel:=image.get_pixel(x,y) if x<ROWS else Color.TRANSPARENT
            var inside:=pixel.a>=.36
            if plain and inside:
                inside=absf(pixel.r-corner.r)+absf(pixel.g-corner.g)+absf(pixel.b-corner.b)>.09
            if left<0 and inside:left=x
            if left>=0 and not inside:
                if x-left>1:
                    rows.append(Vector3i(left,x,y))
                    x0=mini(left,x0)
                    x1=maxi(x,x1)
                    y0=mini(y,y0)
                    y1=maxi(y+1,y1)
                left=-1
    if not rows:return null
    var width:=float(x1-x0)
    var height:=float(y1-y0)
    for run:Vector3i in rows:
        var mid:=(run.x+run.y)*.5
        var start:=(mid-x0)/width-.5
        var radius:=(run.y-run.x)*.5
        var layer:=(y1-run.z-.5)/height
        var v:=(run.z+.5)/ROWS
        var base:=vertices.size()
        # Clockwise caps keep the top of the current layer visible even
        # when the player looks straight down through the open enclosure.
        for top in 2:
            _point(Vector3(start,layer+(top-.5)/height,0.),Vector3.UP*(2*top-1),Vector2(mid/ROWS,v),Vector2(layer,top))
        for side in SIDES:
            var angle:=TAU*side/SIDES
            var normal:=Vector3(cos(angle),0.,sin(angle))
            var pos:=Vector3(start,layer,0.)+normal*radius/width
            var uv:=Vector2((mid+cos(angle)*(radius-.5))/ROWS,v)
            for top in 2:
                _point(pos+Vector3.UP*(top-.5)/height,normal,uv,Vector2(layer,top))
            var a:=base+2+side*2
            var b:=base+2+((side+1)%SIDES)*2
            indices.append_array(PackedInt32Array([a,b,a+1,a+1,b,b+1,base,b,a,base+1,a+1,b+1]))
    var data:=[]
    data.resize(Mesh.ARRAY_MAX)
    data[Mesh.ARRAY_VERTEX]=vertices
    data[Mesh.ARRAY_NORMAL]=normals
    data[Mesh.ARRAY_TEX_UV]=coords
    data[Mesh.ARRAY_TEX_UV2]=levels
    data[Mesh.ARRAY_INDEX]=indices
    var result:=ArrayMesh.new()
    result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
    result.set_meta("aspect",width*aspect/height)
    return result

func _point(point:Vector3,normal:Vector3,uv:Vector2,level:Vector2):
    vertices.append(point)
    normals.append(normal)
    coords.append(uv)
    levels.append(level)
