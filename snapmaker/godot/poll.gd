extends RefCounted
## One read per paired device. Stable IDs keep late replies tied to their host.
signal received(uid: String, data: Dictionary)
var links
var service
var jobs: Dictionary[String, Dictionary] = {}
var readings: Dictionary[String, Dictionary] = {}
var cooldowns: Dictionary[String, int] = {}
var _sequence := 0
var _active := false


func setup(device_links, worker) -> void:
    links = device_links
    service = worker
    _active = true
    links.changed.connect(_reconcile)


func stop() -> void:
    if not _active: return
    _active = false
    links.changed.disconnect(_reconcile)
    for uid: String in jobs.keys(): _cancel(uid)
    readings.clear()
    cooldowns.clear()


func query_all() -> void:
    for record: Dictionary in links.items("printer"):
        _query(record, false)


func query(uid: String) -> void:
    if links.kind_for(uid) == "printer":
        _query(links.entry(uid), true)


func _query(record: Dictionary, force: bool) -> void:
    var uid: String = record.id
    if not _active or jobs.has(uid): return
    if not force and Time.get_ticks_msec() < cooldowns.get(uid, 0): return
    _sequence += 1
    # Request can report a startup failure on a deferred callback.
    jobs[uid] = {"ticket": _sequence, "host": record.host,
        "job": service.request("printer", {"host": record.host}, _receive.bind(uid, _sequence))}


func _receive(data: Dictionary, uid: String, ticket: int) -> void:
    var current: Dictionary = jobs.get(uid, {})
    if not _active or current.get("ticket") != ticket: return
    jobs.erase(uid)
    if links.entry(uid).get("host") != current.host: return
    readings[uid] = {"host": current.host, "data": data}
    var interval := 27000 if data.has("error") else (2300 if data.get("state") == "printing" else 12000)
    cooldowns[uid] = Time.get_ticks_msec() + interval
    received.emit(uid, data)


func _cancel(uid: String) -> void:
    var job: int = jobs[uid].job
    jobs.erase(uid)
    if job: service.cancel(job)


func _reconcile() -> void:
    for uid: String in jobs.keys():
        if links.entry(uid).get("host") != jobs[uid].host: _cancel(uid)
    for uid: String in readings.keys():
        if links.entry(uid).get("host") == readings[uid].host: continue
        readings.erase(uid)
        cooldowns.erase(uid)


static func _port(value:String)->bool:
    return value.length()<=5 and value.is_valid_int() and value.left(1) not in ["+","-"] and int(value)>0 and int(value)<65536

static func printer_host(address:String)->String:
    var pair:=address.strip_edges().split(":")
    if pair.size()>2 or (pair.size()==2 and not _port(pair[1])):return ""
    if not pair[0].is_valid_ip_address():return ""
    var parts:=pair[0].split(".")
    if parts.size()!=4:return ""
    for part in parts:
        if str(int(part))!=part:return ""
    var a:=int(parts[0])
    var b:=int(parts[1])
    if not (a==10 or a==127 or (a==172 and b>=16 and b<32) or (a==192 and b==168)):return ""
    var port:=int(pair[1]) if pair.size()==2 else 7125
    return pair[0] if port==7125 else pair[0]+":"+str(port)
