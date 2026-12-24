class_name ShaderWarmupSet
extends Resource
## One material for every shader the effects, enemies and players use, recorded by tools/record_shader_warmup.gd.
## Only what decides the shader is kept: textures are left out.

## Drawn as plain meshes.
@export var mesh_materials: Array[Material] = []
## Drawn as particles or multimeshes, which need their own version of the shader.
@export var instanced_materials: Array[Material] = []
