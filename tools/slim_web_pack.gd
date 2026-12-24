extends SceneTree
## Makes a web export small enough for itch.io, which refuses browser games holding any file above 200 MB.
## Drops the largest mip levels of big textures inside index.pck. Nothing is recompressed, and only the web export
## is touched. Safe to run twice.
##   godot --headless --path . --script res://tools/slim_web_pack.gd -- <web export folder>

const LIMIT := 200 * 1024 * 1024
const MAX_COLOR := 1280
const MAX_NORMAL := 640
const ALIGN := 32
const DIRECTORY_OFFSET_AT := 32 # Where the header keeps the position of the file list.
const BLOCK_BYTES := {Image.FORMAT_DXT1: 8, Image.FORMAT_DXT5: 16, Image.FORMAT_RGTC_R: 8, Image.FORMAT_RGTC_RG: 16, Image.FORMAT_BPTC_RGBA: 16}


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	quit(_slim(args[0] if not args.is_empty() else "builds/web"))


func _slim(folder: String) -> int:
	var path := folder.path_join("index.pck")
	var pack := FileAccess.open(path, FileAccess.READ)
	if pack == null:
		return _fail("Cannot open " + path)
	var before := pack.get_length()
	if pack.get_buffer(4).get_string_from_ascii() != "GDPC" or not pack.get_32() in [3, 4]:
		return _fail("Unknown pack format in " + path)
	pack.seek(20)
	var flags := pack.get_32()
	if flags & 1:
		return _fail("The pack is encrypted")
	var base := pack.get_64() if flags & 2 else 0
	pack.seek(DIRECTORY_OFFSET_AT)
	var directory_at := pack.get_64()
	pack.seek(0)
	var header := pack.get_buffer(base)

	pack.seek(directory_at)
	var files: Array[Dictionary] = []
	for _i in pack.get_32():
		var name_bytes := pack.get_buffer(pack.get_32())
		files.append({"name": name_bytes, "at": pack.get_64(), "size": pack.get_64(), "md5": pack.get_buffer(16), "flags": pack.get_32()})

	var temp := path + ".tmp"
	var out := FileAccess.open(temp, FileAccess.WRITE)
	if out == null:
		return _fail("Cannot write " + temp)
	out.store_buffer(header)
	var cut := 0
	for file in files:
		pack.seek(base + file["at"])
		var data := pack.get_buffer(file["size"])
		if (file["name"] as PackedByteArray).get_string_from_utf8().ends_with(".ctex"):
			var smaller := _shrink(data)
			if smaller.size() != data.size():
				cut += 1
				data = smaller
				var md5 := HashingContext.new()
				md5.start(HashingContext.HASH_MD5)
				md5.update(data)
				file["md5"] = md5.finish()
		while out.get_position() % ALIGN != 0:
			out.store_8(0)
		file["at"] = out.get_position() - base
		file["size"] = data.size()
		if not data.is_empty():
			out.store_buffer(data)
	while out.get_position() % ALIGN != 0:
		out.store_8(0)
	directory_at = out.get_position()
	out.store_32(files.size())
	for file in files:
		out.store_32((file["name"] as PackedByteArray).size())
		out.store_buffer(file["name"])
		out.store_64(file["at"])
		out.store_64(file["size"])
		out.store_buffer(file["md5"])
		out.store_32(file["flags"])
	out.seek(DIRECTORY_OFFSET_AT)
	out.store_64(directory_at)
	var failed := out.get_error() != OK
	out.close()
	pack.close()
	if failed:
		DirAccess.remove_absolute(temp)
		return _fail("Writing failed, the export is unchanged")
	if DirAccess.rename_absolute(temp, path) != OK:
		return _fail("Cannot replace " + path)

	var after := FileAccess.open(path, FileAccess.READ).get_length()
	_update_page(folder.path_join("index.html"), after)
	print("  Web pack: %.0f MB -> %.0f MB (%d textures reduced)" % [before / 1048576.0, after / 1048576.0, cut])
	if after > LIMIT:
		return _fail("Still above itch.io's 200 MB limit. Lower MAX_COLOR or MAX_NORMAL in tools/slim_web_pack.gd")
	return 0


## A .ctex is a header followed by every mip level, largest first.
func _shrink(data: PackedByteArray) -> PackedByteArray:
	if data.size() < 52 or data.slice(0, 4).get_string_from_ascii() != "GST2" or data.decode_u32(36) != 0:
		return data
	var width := data.decode_u16(40)
	var height := data.decode_u16(42)
	var mips := data.decode_u32(44)
	var format := data.decode_u32(48)
	if not BLOCK_BYTES.has(format):
		return data
	var limit := MAX_NORMAL if format == Image.FORMAT_RGTC_RG else MAX_COLOR
	var skip := 0
	while maxi(width, height) > limit and mips > 0 and width % 8 == 0 and height % 8 == 0:
		skip += (width / 4) * (height / 4) * int(BLOCK_BYTES[format])
		width /= 2
		height /= 2
		mips -= 1
	if skip == 0:
		return data
	var head := data.slice(0, 52)
	head.encode_u32(8, width)
	head.encode_u32(12, height)
	head.encode_u16(40, width)
	head.encode_u16(42, height)
	head.encode_u32(44, mips)
	head.append_array(data.slice(52 + skip))
	return head


## The page uses the size for its loading bar.
func _update_page(page: String, size: int) -> void:
	var text := FileAccess.get_file_as_string(page)
	var fixed := RegEx.create_from_string("\"index\\.pck\":\\d+").sub(text, "\"index.pck\":%d" % size)
	if text.is_empty() or fixed == text:
		return
	var out := FileAccess.open(page, FileAccess.WRITE)
	out.store_string(fixed)


func _fail(message: String) -> int:
	printerr("  [ERROR] " + message)
	return 1
