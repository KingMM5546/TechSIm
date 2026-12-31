extends RefCounted
## One Windows writer per user folder. A normal file open allows a second
## writer in this runtime, but an open handle prevents deletion. Publish a
## unique marker BEFORE looking for competitors. The later opener must see
## the earlier handle, even when two copies launch at nearly the same time.
## A crash drops the OS handle, leaving only an empty, reclaimable marker.
var _held:FileAccess
var _folder:String

func acquire(folder:="user://")->Error:
	if _held:return OK if folder==_folder else ERR_ALREADY_IN_USE
	var dir:=DirAccess.open(folder)
	if not dir:return ERR_CANT_OPEN
	var nonce:=get_instance_id() ^ Time.get_ticks_usec()
	var own:="techsim-open.%d.%d.lock"%[OS.get_process_id(),nonce]
	if dir.file_exists(own):return ERR_ALREADY_IN_USE
	_held=FileAccess.open(folder.path_join(own),FileAccess.WRITE_READ)
	if not _held:return ERR_CANT_CREATE
	_folder=folder
	var result:=_check(dir,own)
	if result!=OK:release()
	return result

func _check(dir:DirAccess,own:String)->Error:
	# Fail closed if the filesystem allows unlinking an open file, or if we
	# can't even enumerate our own marker. Don't touch other markers there.
	if dir.remove(own)==OK:return ERR_UNAVAILABLE
	dir.include_hidden=true
	var files:=dir.get_files()
	if own not in files:return ERR_FILE_CANT_READ
	for other in files:
		if other==own or not other.begins_with("techsim-open."):continue
		var parts:=other.split(".")
		if parts.size()!=4 or parts[3]!="lock" or not parts[1].is_valid_int() or not parts[2].is_valid_int():continue
		if dir.is_link(other):return ERR_INVALID_DATA
		var marker:=FileAccess.open(_folder.path_join(other),FileAccess.READ)
		if not marker:
			if dir.file_exists(other):return ERR_ALREADY_IN_USE
			continue
		var empty:=marker.get_length()==0
		marker.close()
		if not empty:return ERR_INVALID_DATA
		# Never replace an existing marker. Delete only an abandoned empty
		# file. A live holder that remains present wins this attempt.
		if dir.remove(other)!=OK and dir.file_exists(other):return ERR_ALREADY_IN_USE
	return OK

func release():
	if not _held:return
	var path:=_held.get_path()
	_held.close()
	_held=null
	DirAccess.remove_absolute(path)
