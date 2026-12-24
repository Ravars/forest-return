@tool
extends EditorExportPlugin
## Swaps big textures for smaller ones while exporting to Web or Android. An imported texture already holds
## half-size copies of itself (mipmaps), so the largest are left out: nothing is recompressed.
## itch.io refuses browser games holding a file above 200 MB, and phones need less memory and a smaller download.

## Largest side in pixels, per platform.
const LIMITS := {
	"Web": {"color": 1280, "normal": 640},
	"Android": {"color": 1280, "normal": 640},
}
## Raise this after changing how textures are made smaller, so that Godot does not reuse its cached results.
const VERSION := 1
const BLOCK_BYTES := {
	Image.FORMAT_DXT1: 8, Image.FORMAT_DXT5: 16, Image.FORMAT_RGTC_R: 8, Image.FORMAT_RGTC_RG: 16, Image.FORMAT_BPTC_RGBA: 16,
	Image.FORMAT_ETC2_R11: 8, Image.FORMAT_ETC2_RG11: 16, Image.FORMAT_ETC2_RGB8: 8, Image.FORMAT_ETC2_RGBA8: 16,
}
const NORMAL_FORMATS := [Image.FORMAT_RGTC_RG, Image.FORMAT_ETC2_RG11]

var _platform: String = ""
var _variant: String = ""
var _count: int = 0
var _saved: int = 0


func _get_name() -> String:
	return "SmallerTextures"


func _begin_customize_resources(platform: EditorExportPlatform, features: PackedStringArray) -> bool:
	_platform = platform.get_os_name()
	_variant = "etc2" if "etc2" in features else "s3tc"
	_count = 0
	_saved = 0
	return LIMITS.has(_platform)


func _get_customization_configuration_hash() -> int:
	return hash([VERSION, _platform, _variant, LIMITS.get(_platform)])


func _customize_resource(resource: Resource, path: String) -> Resource:
	if path.is_empty() or not resource is CompressedTexture2D:
		return null
	var config := ConfigFile.new()
	if config.load(path + ".import") != OK:
		return null
	var stored := String(config.get_value("remap", "path.%s" % _variant, ""))
	if stored.is_empty():
		return null
	return _shrink(FileAccess.get_file_as_bytes(stored))


func _end_customize_resources() -> void:
	if _count > 0:
		print("Smaller Textures: %d textures reduced, %.0f MB saved" % [_count, _saved / 1048576.0])


## A .ctex is a header followed by every mip level, largest first.
func _shrink(data: PackedByteArray) -> Texture2D:
	if data.size() < 52 or data.slice(0, 4).get_string_from_ascii() != "GST2" or data.decode_u32(36) != 0:
		return null
	var width := data.decode_u16(40)
	var height := data.decode_u16(42)
	var mips := data.decode_u32(44)
	var format := data.decode_u32(48)
	if not BLOCK_BYTES.has(format):
		return null
	var limit: int = LIMITS[_platform]["normal" if format in NORMAL_FORMATS else "color"]
	var skip := 0
	while maxi(width, height) > limit and mips > 0 and width % 8 == 0 and height % 8 == 0:
		skip += (width / 4) * (height / 4) * int(BLOCK_BYTES[format])
		width /= 2
		height /= 2
		mips -= 1
	if skip == 0:
		return null
	var image := Image.create_from_data(width, height, mips > 0, format as Image.Format, data.slice(52 + skip))
	if image == null or image.is_empty():
		push_error("Smaller Textures: could not read a texture, it is exported at full size")
		return null
	_count += 1
	_saved += skip
	return ImageTexture.create_from_image(image)
