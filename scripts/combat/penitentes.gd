extends "res://scripts/combat/anillo.gd"
## Los dos antiguos coristas tienen recursos propios. La invocación del jefe
## sigue usando sus esbirros originales y su propia secuencia.
const PUNO=preload("res://congregacion/audio/puno.wav")
const AIRE=preload("res://congregacion/audio/aire.wav")
var llora:=false
var retrato:=false
var destino:=Vector2.ZERO
var fuerte:=false
var roto:=false
var grave:=false
var reserva:=0.
var caidas:Texture2D
var muere:=false
var aviso:=0.
var voz:AudioStreamPlayer
var ancho:=0.
var alto:=0.

func penitente()->bool:return true

func setup(combat,_restored:bool):
	battle=combat
	members[0]=battle.enemy
	llora=battle.enemy.enemy_data.resource_path.ends_with("/llora.tres")
	battle.enemy.hide()
	battle.enemy.detection_area.collision_layer=0
	battle.targeting_line.zones=pick
	battle.combat_ui.ritual_layout.reflow()
	detail=Label.new()
	add_child(detail)
	detail.hide()
	Stage.mount(battle,"interprete" if llora else "bailarin",null,false)
	voz=AudioStreamPlayer.new()
	add_child(voz)
	voz.bus=AudioManager.mix162.route("impacto")
	tejer()

func preparar_turno():pass

func intent(model:EnemyVisual)->Dictionary:
	var m:=model.active_intention().duplicate()
	if m.name=="Romper la losa" and battle.player_block>=8:
		m.value=8
		m.name="Puño detenido"
	elif m.name=="Desbordamiento" and battle.bv.ataques>=2:
		m.value=5
		m.name="Cuenco volcado"
	return m

func pick(at:Vector2)->Node:
	if living(0) and (Rect2(feet()-Vector2(ancho*.45,alto),Vector2(ancho*.9,alto+10)).has_point(at) or panel(0).has_point(at)):
		return members[0]
	return null

func hurt(model:EnemyVisual,strong:bool):
	muere=model.current_health<=0
	grave=strong
	reserva=nivel
	clip="dolor"
	age=0.
	duration=1.12 if muere else (.28 if strong else .18)
	await get_tree().create_timer(duration,false).timeout
	if muere:hide()
	else:
		aviso=0.
		clip=""

func act(model:EnemyVisual,move:Dictionary,mult:float):
	retumbo=false
	fuerte=model.current_intention_index%3==2
	roto=move.name in ["Puño detenido","Cuenco volcado"]
	clip="recoger" if move.type=="BLOCK" else "descargar"
	var clea=battle.player_visual.clea
	destino=to_local(clea.to_global(clea.follow))+Vector2(107 if battle.player_block else 41,-153 if llora else -42)
	age=0.
	duration=.72 if clip=="recoger" else (1.04 if fuerte else .78)
	voz.stream=AIRE
	voz.volume_db=-10.
	voz.pitch_scale=.77 if fuerte else 1.04
	voz.play()
	await get_tree().create_timer(duration-(.15 if clip=="descargar" else 0.),false).timeout
	await battle._execute_enemy_action(model,move,mult)
	await get_tree().create_timer(maxf(.01,duration+.46-age),false).timeout
	aviso=1. if clip=="recoger" else 0.
	clip=""


const GOLPES=[
	[206.0, 481.0, 0, 309.0, 217.0, 636.603210449219, 268.642608642578],
	[206.0, 481.0, 0, 310.806213378906, 214.290679931641, 641.159973144531, 259.0],
	[206.0, 481.0, 0, 312.612426757812, 211.581344604492, 645.716613769531, 249.348205566406],
	[206.0, 481.0, 0, 310.806213378906, 213.387557983398, 641.159973144531, 257.0],
	[206.0, 481.0, 0, 302.67822265625, 222.418655395508, 622.811462402344, 290.555450439453],
	[206.0, 481.0, 0, 299.968902587891, 228.740417480469, 611.981079101562, 310.085876464844],
	[189.043731689453, 486.740570068359, 0, 303.581359863281, 224.224868774414, 618.578857421875, 300.050964355469],
	[172.780960083008, 471.068176269531, 0, 310.806213378906, 216.096893310547, 634.333374023438, 276.116058349609],
	[142.988372802734, 444.196105957031, 0, 318.934204101562, 206.162689208984, 652.315856933594, 245.603363037109],
	[105.773986816406, 405.372863769531, 0, 327.965270996094, 198.034713745117, 664.806396484375, 222.258483886719],
	[69.0692596435547, 354.305999755859, 0, 336.09326171875, 192.616058349609, 675.718933105469, 199.801620483398],
	[40.8423309326172, 296.006256103516, 0, 341.511901855469, 189.003631591797, 680.787353515625, 185.95166015625],
	[26.2525634765625, 246.907531738281, 0, 344.221252441406, 187.197402954102, 679.332336425781, 181.649307250977],
	[20.7694702148438, 215.848434448242, 0, 345.124359130859, 186.294296264648, 674.998901367188, 182.178604125977],
	[17.2369384765625, 204.76708984375, 0, 343.318145751953, 186.294296264648, 669.661560058594, 187.770568847656],
	[7.5128173828125, 240.061401367188, 0, 329.771514892578, 190.809844970703, 623.539794921875, 250.850280761719],
	[1.84233093261719, 307.006256103516, 0, 306.290679931641, 198.93782043457, 592.300842285156, 370.928100585938],
	[30.6338195800781, 404.078002929688, 0, 279.197418212891, 213.387557983398, 640.245056152344, 436.320159912109],
	[99.9815979003906, 481.419342041016, 0, 259.329010009766, 230.546630859375, 638.244140625, 435.188415527344],
	[142.0, 481.0, 0, 249.394821166992, 251.318130493164, 640.245056152344, 436.320159912109],
	[142.0, 481.0, 0, 252.104141235352, 258.542999267578, 640.245056152344, 436.320159912109],
	[144.0, 478.0, 0, 259.329010009766, 249.511917114258, 624.341979980469, 429.374664306641],
	[155.0, 474.0, 0, 271.069427490234, 237.771499633789, 589.254577636719, 400.340515136719],
	[172.0, 476.0, 0, 283.712951660156, 227.837310791016, 580.191589355469, 343.512664794922],
	[192.0, 479.0, 0, 298.162689208984, 220.612442016602, 610.983459472656, 295.465881347656],
	[213.0, 477.0, 0, 326.159057617188, 209.775131225586, 636.685119628906, 261.115447998047],
	[224.0, 469.0, 0, 344.221252441406, 205.259582519531, 639.992370605469, 253.278198242188],
	[230.0, 466.0, 0, 353.252319335938, 208.872024536133, 637.815490722656, 262.804443359375],
	[220.0, 475.0, 0, 334.287048339844, 218.806213378906, 639.68603515625, 273.129547119141],
	[211.0, 481.0, 0, 318.031097412109, 220.612442016602, 638.787780761719, 277.076049804688],
	[206.0, 481.0, 0, 309.903106689453, 215.64533996582, 638.875, 263.852447509766],
	[206.0, 481.0, 0, 311.709320068359, 212.936004638672, 643.439208984375, 254.175262451172],
	[206.0, 481.0, 0, 311.709320068359, 212.484451293945, 643.439208984375, 253.175262451172],
	[206.0, 481.0, 0, 309.903106689453, 215.193786621094, 638.875, 262.862457275391],
	[206.0, 481.0, 0, 305.839111328125, 219.709320068359, 629.608764648438, 279.789337158203],
	[206.0, 481.0, 0, 301.323577880859, 225.579528808594, 617.288391113281, 300.495971679688],
	[197.510559082031, 483.925079345703, 0, 301.775115966797, 226.482635498047, 615.239440917969, 305.115966796875],
	[180.837265014648, 479.177398681641, 0, 307.193786621094, 220.160888671875, 626.298278808594, 288.325012207031],
	[157.5869140625, 458.35986328125, 0, 314.870208740234, 211.129791259766, 643.335693359375, 260.967102050781],
	[123.634979248047, 425.9658203125, 0, 323.449737548828, 202.098709106445, 658.579711914062, 233.935501098633],
	[86.12451171875, 381.154876708984, 0, 332.029266357422, 195.325393676758, 670.286315917969, 211.033569335938],
	[53.3929443359375, 326.141235351562, 0, 338.802581787109, 190.809844970703, 678.255554199219, 192.876922607422],
	[32.4870300292969, 271.852935791016, 0, 342.866577148438, 188.100524902344, 680.068908691406, 183.801620483398],
	[23.0975952148438, 231.467163085938, 0, 344.672790527344, 186.745849609375, 677.181579589844, 181.916534423828],
	[18.9477844238281, 210.3154296875, 0, 344.221252441406, 186.294296264648, 672.337829589844, 184.976379394531],
	[11.958251953125, 222.48681640625, 0, 336.544830322266, 188.55207824707, 646.030456542969, 218.696472167969],
	[3.08251953125, 274.093444824219, 0, 318.031097412109, 194.873840332031, 591.311645507812, 314.73388671875],
	[12.5799560546875, 358.194885253906, 0, 292.744049072266, 206.162689208984, 611.067993164062, 407.221618652344],
	[62.4545288085938, 447.216064453125, 0, 269.263214111328, 221.967102050781, 639.276489257812, 435.662048339844],
	[120.644241333008, 482.422302246094, 0, 254.361907958984, 240.932388305664, 639.228637695312, 435.842071533203],
	[142.0, 481.0, 0, 250.749481201172, 254.930572509766, 640.245056152344, 436.320159912109],
	[143.0, 479.5, 0, 255.716583251953, 254.027465820312, 632.157287597656, 433.322204589844],
	[149.5, 476.0, 0, 265.19921875, 243.641708374023, 604.626770019531, 416.681823730469],
	[163.5, 475.0, 0, 277.391204833984, 232.804397583008, 576.981506347656, 374.198547363281],
	[182.0, 477.5, 0, 290.937835693359, 224.224868774414, 592.531433105469, 320.443420410156],
	[199.0, 480.0, 0, 303.581359863281, 218.806213378906, 623.345092773438, 282.275451660156],
	[209.5, 479.0, 0, 317.579528808594, 213.387557983398, 636.771789550781, 264.589324951172],
	[218.5, 473.0, 0, 335.190155029297, 207.517364501953, 638.421569824219, 257.021392822266],
	[215.5, 478.0, 0, 326.159057617188, 219.709320068359, 639.33349609375, 274.934967041016],
	[21.3423309326172, 301.506256103516, 0, 323.901306152344, 193.970718383789, 606.433776855469, 282.379058837891],
	[206.0, 481.0, 0, 317.127990722656, 214.290679931641, 641.718811035156, 265.702606201172],
	[207.440002441406, 480.160003662109, 0, 333.383941650391, 207.96891784668, 648.069152832031, 261.831756591797],
	[210.320007324219, 478.480010986328, 0, 353.252319335938, 198.93782043457, 652.114685058594, 258.745849609375],
	[215.119995117188, 475.679992675781, 0, 367.702087402344, 194.422271728516, 646.922607421875, 265.664489746094],
	[220.880004882812, 472.320007324219, 0, 371.314514160156, 197.131607055664, 633.893798828125, 282.275848388672],
	[223.279998779297, 470.920013427734, 0, 364.089630126953, 206.162689208984, 624.981018066406, 295.585571289062],
	[222.320007324219, 471.480010986328, 0, 351.446105957031, 217.903106689453, 621.048156738281, 302.947845458984],
	[218.959991455078, 473.440002441406, 0, 335.190155029297, 224.224868774414, 620.293701171875, 301.252899169922],
	[213.679992675781, 476.519989013672, 0, 319.837310791016, 226.03108215332, 624.2470703125, 292.55224609375],
	[209.839996337891, 478.760009765625, 0, 305.387573242188, 222.418655395508, 625.062438964844, 281.676025390625],
	[207.440002441406, 480.160003662109, 0, 301.775115966797, 218.806213378906, 628.601440429688, 273.339782714844],
	[206.479995727539, 480.720001220703, 0, 306.290679931641, 217.0, 633.723815917969, 269.565063476562],
	[206.0, 481.0, 0, 309.0, 217.0, 636.603210449219, 268.642608642578],
	[207.919998168945, 479.880004882812, 0, 327.965270996094, 211.581344604492, 643.468505859375, 266.643981933594],
	[213.199996948242, 476.799987792969, 0, 355.961669921875, 201.647155761719, 645.689453125, 268.015960693359],
	[221.360000610352, 472.040008544922, 0, 371.314514160156, 194.422271728516, 632.749450683594, 281.205932617188],
	[225.679992675781, 469.519989013672, 0, 365.895843505859, 199.840927124023, 620.908142089844, 296.512634277344],
	[222.839996337891, 470.079986572266, 0, 358.760009765625, 209.919998168945, 617.281433105469, 300.682098388672],
	[214.759994506836, 472.600006103516, 0, 341.279998779297, 224.759994506836, 614.338806152344, 303.106719970703],
	[202.880004882812, 476.239990234375, 0, 321.559997558594, 242.520004272461, 603.335327148438, 317.53662109375],
	[187.240005493164, 479.880004882812, 0, 301.359985351562, 265.119995117188, 588.547241210938, 364.800506591797],
	[171.220001220703, 481.0, 0, 286.059997558594, 289.52001953125, 633.800537109375, 430.127624511719],
	[155.240005493164, 481.0, 0, 275.519989013672, 322.839996337891, 640.245056152344, 436.320159912109],
	[140.199996948242, 481.0, 0, 265.600006103516, 354.200012207031, 640.245056152344, 436.320159912109],
	[128.919998168945, 481.0, 0, 258.160003662109, 377.720001220703, 640.245056152344, 436.320159912109],
	[122.339996337891, 481.0, 0, 253.820007324219, 391.440002441406, 640.245056152344, 436.320159912109],
	[118.580001831055, 481.0, 0, 251.339996337891, 399.279998779297, 640.245056152344, 436.320159912109],
	[115.76000213623, 481.0, 0, 249.479995727539, 405.159973144531, 640.245056152344, 436.320159912109],
	[113.410003662109, 481.0, 0, 247.929992675781, 410.059997558594, 640.245056152344, 436.320159912109],
	[112.0, 481.0, 0, 247.0, 413.0, 640.245056152344, 436.320159912109]
]
const LAGRIMAS=[
	[940.0, 248.0, 0, 900.0, 123.0],
	[942.0, 245.0, 0.01, 902.0, 120.0],
	[944.0, 242.0, 0.02, 904.0, 117.0],
	[943.0, 243.0, 0.01, 903.0, 119.0],
	[936.0, 254.0, 0, 896.0, 129.0],
	[933.0, 258.0, 0, 893.0, 134.0],
	[936.0, 254.0, 0, 896.0, 130.0],
	[940.0, 248.0, 0, 900.0, 123.0],
	[947.0, 240.0, 0.02, 904.0, 117.0],
	[953.0, 232.0, 0.04, 909.0, 112.0],
	[961.0, 221.0, 0.07, 914.0, 107.0],
	[968.0, 212.0, 0.1, 917.0, 103.0],
	[970.0, 206.0, 0.13, 918.0, 101.0],
	[968.0, 203.0, 0.14, 916.0, 101.0],
	[964.0, 202.0, 0.12, 912.0, 102.0],
	[946.0, 207.0, -0.04, 902.0, 106.0],
	[922.0, 218.0, -0.29, 886.0, 112.0],
	[898.0, 232.0, -0.62, 869.0, 118.0],
	[880.0, 244.0, -0.94, 855.0, 125.0],
	[870.0, 253.0, -1.16, 848.0, 132.0],
	[868.0, 257.0, -1.26, 847.0, 136.0],
	[872.0, 260.0, -1.21, 852.0, 138.0],
	[887.0, 262.0, -0.96, 863.0, 135.0],
	[907.0, 259.0, -0.57, 877.0, 130.0],
	[926.0, 253.0, -0.22, 890.0, 126.0],
	[949.0, 242.0, 0.06, 918.0, 116.0],
	[963.0, 235.0, 0.18, 936.0, 112.0],
	[974.0, 233.0, 0.29, 945.0, 115.0],
	[963.0, 244.0, 0.2, 925.0, 124.0],
	[949.0, 251.0, 0.08, 909.0, 127.0],
	[941.0, 246.5, 0.005, 901.0, 121.5],
	[943.0, 243.5, 0.015, 903.0, 118.5],
	[943.5, 242.5, 0.015, 903.5, 118.0],
	[941.5, 245.5, 0.005, 901.5, 121.0],
	[938.0, 251.0, 0.0, 898.0, 126.0],
	[934.5, 256.0, 0.0, 894.5, 131.5],
	[934.5, 256.0, 0.0, 894.5, 132.0],
	[938.0, 251.0, 0.0, 898.0, 126.5],
	[943.5, 244.0, 0.01, 902.0, 120.0],
	[950.0, 236.0, 0.03, 906.5, 114.5],
	[957.0, 226.5, 0.055, 911.5, 109.5],
	[964.5, 216.5, 0.085, 915.5, 105.0],
	[969.0, 209.0, 0.115, 917.5, 102.0],
	[969.0, 204.5, 0.135, 917.0, 101.0],
	[966.0, 202.5, 0.13, 914.0, 101.5],
	[955.0, 204.5, 0.04, 907.0, 104.0],
	[934.0, 212.5, -0.165, 894.0, 109.0],
	[910.0, 225.0, -0.455, 877.5, 115.0],
	[889.0, 238.0, -0.78, 862.0, 121.5],
	[875.0, 248.5, -1.05, 851.5, 128.5],
	[869.0, 255.0, -1.21, 847.5, 134.0],
	[870.0, 258.5, -1.235, 849.5, 137.0],
	[879.5, 261.0, -1.085, 857.5, 136.5],
	[897.0, 260.5, -0.765, 870.0, 132.5],
	[916.5, 256.0, -0.395, 883.5, 128.0],
	[933.0, 250.5, -0.11, 895.0, 124.5],
	[944.5, 245.0, 0.03, 909.0, 119.5],
	[956.0, 238.5, 0.12, 927.0, 114.0],
	[956.0, 247.5, 0.14, 917.0, 125.5],
	[945.0, 215.0, -0.095, 901.5, 107.5],
	[940.0, 248.0, 0.0, 909.0, 120.0, 0, 0],
	[943.0, 245.839996337891, 0.024, 927.0, 113.0, 0, 0],
	[949.0, 241.520004272461, 0.072, 949.0, 103.0, 0, 0],
	[959.0, 234.320007324219, 0.152, 965.0, 98.0, 0, 0],
	[971.0, 225.679992675781, 0.248, 969.0, 101.0, 0, 0],
	[976.0, 222.080001831055, 0.288, 961.0, 111.0, 0, 0],
	[974.0, 223.520004272461, 0.272, 947.0, 124.0, 0, 0],
	[967.0, 228.559997558594, 0.216, 929.0, 131.0, 0, 0],
	[956.0, 236.479995727539, 0.128, 912.0, 133.0, 0, 0],
	[948.0, 242.240005493164, 0.064, 896.0, 129.0, 0, 0],
	[943.0, 245.839996337891, 0.024, 892.0, 125.0, 0, 0],
	[941.0, 247.279998779297, 0.008, 897.0, 123.0, 0, 0],
	[940.0, 248.0, 0.0, 900.0, 123.0, 0, 0],
	[944.0, 245.119995117188, 0.032, 921.0, 117.0, 0, 0],
	[955.0, 237.199996948242, 0.12, 952.0, 106.0, 0, 0],
	[972.0, 224.960006713867, 0.256, 969.0, 98.0, 0, 0],
	[981.0, 218.479995727539, 0.328, 963.0, 104.0, 0, 0],
	[977.700012207031, 219.919998168945, 0.312, 948.514587402344, 117.400100708008, 0, 0],
	[966.099975585938, 226.399993896484, 0.24, 928.58935546875, 135.234191894531, 0, 0],
	[949.200012207031, 236.60563659668, 0.129113425925926, 905.317077636719, 157.568023681641, 0, 0],
	[929.700012207031, 259.486785888672, -0.0849988854595336, 879.510986328125, 188.002655029297, 0, 0],
	[915.950012207031, 304.124816894531, -0.457064471879287, 856.559875488281, 224.617248535156, 0, 0],
	[904.900024414062, 362.16015625, -0.9296875, 838.486389160156, 272.384094238281, 0, 0],
	[894.5, 404.497192382812, -1.274468021262, 822.618041992188, 317.849700927734, 0, 0],
	[886.700012207031, 415.0, -1.36, 811.462951660156, 352.22509765625, 0, 0],
	[882.150024414062, 415.0, -1.36, 805.25634765625, 372.371765136719, 0, 0],
	[879.549987792969, 415.0, -1.36, 801.81005859375, 383.912048339844, 0, 0],
	[877.599975585938, 415.0, -1.36, 799.273559570312, 392.579650878906, 0, 0],
	[875.974975585938, 415.0, -1.36, 797.19140625, 399.810363769531, 0, 0],
	[875.0, 415.0, -1.36, 795.955993652344, 404.151947021484, 0, 0]
]

# Guardia y ataque 0–59, daño 60–72, muerte 73–89.
const IDLE=[0,30,1,31,2,32,3,33]
const HERIDA=[60,61,62,67,68,69,70,71,72]
const CARGAR=[0,34,4,35,5,36,6,37,7,38,8,39,9,40,10,41,11,42,12,12,42,11,41,10,40,9,39,8]
const PESO=[8,39,9,40,10,41,11,42,12,43,13,44,14]
const RAPIDO=[0,34,4,35,5,36,6,37,7,38,8,39,9,40,10,41,11]
const CAIDA=[14,45,15,46,16,47,17,48,18,49]
const CORTE=[11,59,16,47,17,48,18,49]
const VUELTA=[20,51,21,52,22,53,23,54,24,55,0]
var pasos:Texture2D
var atlas:Texture2D
var nivel:=.18
var cuadro:=0
var retumbo:=false
var boca:=Vector2.ZERO
var ancla:=Vector2.ZERO
var giro:=0.
var escala:=1.

func tejer():
	alto=410. if llora else 391.
	ancho=alto*(1002. if llora else 1090.)/724.
	escala=alto/500.
	var ruta:="res://art/penitentes/"+("llora" if llora else "golpea")
	atlas=load(ruta+".res")
	if not retrato:caidas=load(ruta+"_caida.res")
	pasos=load(ruta+"_pasos.res")
	texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS

func celda(lista:Array,t:float)->int:
	return lista[clampi(floori(t*lista.size()),0,lista.size()-1)]

func pose()->int:
	if clip=="dolor":
		var t:=age/duration
		if muere:return 73+clampi(floori(t*21.),0,16)
		if grave:return 60+clampi(floori(t*13.),0,12)
		return celda(HERIDA,t)
	if clip=="recoger":
		var u:=clampf(age/(duration+.45),0.,1.)
		return celda(CARGAR,lerpf(u,smoothstep(0.,1.,u),.36))
	if clip=="descargar":
		var t:=age/duration
		# El agua empieza a salir por el borde antes del contacto con el suelo.
		var cima:=(.39 if llora else .46) if fuerte else (.40 if llora else .45)
		var salida:=cima+(.078 if fuerte else .025)
		if t<cima:
			var u:=t/cima
			return celda(PESO if fuerte else RAPIDO,lerpf(u,smoothstep(0.,1.,u),.37))
		if t<salida:return 14 if fuerte else 11
		if t<.71:
			var u:=(t-salida)/(.71-salida)
			return celda(CAIDA if fuerte else CORTE,u)
		if t<.76:return 19
		if t<.80:return 50
		if t<1.:return 20
		var u:=clampf((age-duration)/.46,0.,1.)
		return celda(VUELTA,lerpf(u,smoothstep(0.,1.,u),.53))
	if aviso>.05:
		return celda([0,34,4,6,37,7,38,8],aviso)
	return celda(IDLE,fposmod(clock,2.9)/2.9)

func _process(dt:float):
	clock+=dt
	age+=dt
	var fase:=0
	if battle and living(0):
		detail.text=members[0].enemy_data.tactical_hint
		fase=members[0].current_intention_index%3
		if clip=="" and fase==2:
			aviso=move_toward(aviso,1.,dt*3.)
	cuadro=pose()
	if llora:
		var meta:float=[.42,.17,1.][fase]
		if retrato:meta=.18+.82*(.5-.5*cos(clock*1.23))
		if clip=="recoger":meta=.17+.83*smoothstep(.03,.89,age)
		if clip=="descargar":
			if age>.62*duration:meta=.0
			elif fuerte:meta=1.
		if muere:nivel=reserva*(1.-smoothstep(.28,.56,age/duration))
		else:nivel=move_toward(nivel,meta,dt*((2.6 if fuerte else 1.5) if meta<nivel else (1.52 if clip=="recoger" else .32)))
	elif clip=="descargar" and not retumbo and age>=duration*.71:
		retumbo=true
		voz.stream=PUNO
		voz.pitch_scale=.72 if fuerte else .96
		voz.volume_db=-6.
		voz.play()
	queue_redraw()

func _draw():
	if not atlas:return
	var pie:=Vector2.ZERO if retrato else feet()
	var q:Array=(LAGRIMAS if llora else GOLPES)[cuadro]
	var referencia:=Vector2(1154 if llora else 377,490)
	var golpe:=age-duration*.71
	var sacudida:=0.
	if clip=="descargar" and not llora and golpe>0.:
		sacudida=sin(golpe*57.)*exp(-golpe*15.)*(11. if fuerte else 6.)
	var base:=pie+Vector2(0,sacudida)
	var fade:=1.-smoothstep(.73,.99,age/duration) if muere else 1.
	var factor:=escala/.922
	var area:=Rect2(base-Vector2(429 if llora else 394,540)*factor,Vector2(800,576)*factor)
	var src:=Rect2(Vector2(cuadro%5,(cuadro%30)/5)*Vector2(800,576),Vector2(800,576))
	ancla=base+(Vector2(q[0],q[1])-referencia)*escala
	boca=base+(Vector2(q[3],q[4])-referencia)*escala
	giro=q[2]
	Stage.shadow(self,pie,ancho*.39,fade)
	if not llora:
		var altura:=clampf((pie.y-ancla.y)/215.,0.,1.)
		Stage.shadow(self,Vector2(ancla.x,pie.y),91.+39.*altura,(1.-.74*altura)*fade)
		var trasero:=base+(Vector2(q[5],q[6])-referencia)*escala
		Stage.shadow(self,Vector2(trasero.x,pie.y),65.,fade*clampf(1.-(pie.y-trasero.y)/240.,.14,.84))
	var hoja:=caidas if cuadro>=60 else (pasos if cuadro>=30 else atlas)
	draw_texture_rect_region(hoja,area,src,Color(1,1,1,fade))
	if llora and nivel>.01:cuenco()
	if muere:
		var t:=age/duration
		if llora and reserva>.01:
			var labio:=ancla+Vector2(-55.,0).rotated(giro)*escala
			var fin:=pie+Vector2(-294.*escala,-4.)
			var u:=smoothstep(.28,.48,t)
			var cola:=smoothstep(.54,.68,t)
			if u>cola:
				var hilo:=PackedVector2Array()
				for i in 17:
					var v:=lerpf(cola,u,i/16.)
					hilo.append(Vector2(lerpf(labio.x,fin.x,v),lerpf(labio.y,fin.y,v*v)))
				draw_polyline(hilo,Color("881627"),13.*reserva,true)
				draw_polyline(hilo,Color("ed8244"),2.*reserva,true)
			var radio:=smoothstep(.46,.76,t)*95.*sqrt(reserva)
			if radio>1.:
				draw_set_transform(fin,0.,Vector2(1.,.12))
				draw_circle(Vector2.ZERO,radio,Color("741629",fade))
				draw_set_transform(Vector2.ZERO)
			salpicadura(fin,age-duration*.48,reserva*.48,true)
		elif not llora:
			salpicadura(Vector2(ancla.x,pie.y),age-duration*.48,.37,false)
		return
	if clip!="descargar":return
	if llora:derrame()
	else:
		# El segundo brazo se planta en la pose 17. La onda nace al rematar.
		var apoyo:=pie+Vector2((GOLPES[17][5]-377.)*escala,0.)
		salpicadura(apoyo,age-duration*(.641 if fuerte else .593),.43,false)
		losa(pie,golpe)

func cuenco():
	var caudal:=1.-smoothstep(.14,.76,absf(giro))
	var centro:=ancla+Vector2(0,5.-nivel*10.).rotated(giro)-Vector2(6.*absf(giro),0)
	var color:=Color("ae2330")
	# Menisco, reflejos de la bóveda y pequeñas ondas en la superficie.
	if nivel>.01:
		var r:=escala*(12.+50.*sqrt(nivel))
		var h:=(3.+11.*nivel)*escala
		draw_set_transform(centro,giro*.79,Vector2(1.,h/r))
		draw_circle(Vector2.ZERO,r,Color("500c18"))
		draw_circle(Vector2(0,-1),r*.91,color)
		draw_set_transform(Vector2.ZERO)
		for i in 3:
			var p:=PackedVector2Array()
			for j in 19:
				var u:=j/18.*2.-1.
				var y:=sin(5.*u+clock*6.+i)*1.7+(i-1)*h*.47
				p.append(centro+Vector2(u*r*(.94-.15*i),y).rotated(giro*.79))
			draw_polyline(p,Color("ffb970",.83 if i==0 else .48),1.7,true)
		if nivel>.77 and caudal>.5:
			for i in 4:
				var u:=fposmod(clock*.94+i*.31,1.)
				var pos:=ancla+Vector2(-34.+i*19.,8.).rotated(giro)
				draw_line(pos,pos+Vector2(1.,u*35.),Color("ce422a",1.-u*.65),2.7,true)
				draw_circle(pos+Vector2(1.,u*35.),2.6,Color("ffb46a",1.-u))
	if caudal<=0.:return
	for i in 3:
		var origen:=boca+Vector2(i*8.-5.,i*5.)
		var punto:=Vector2(origen.x,centro.y)
		punto.x=clampf(punto.x,centro.x-41.,centro.x+40.)
		var u:=fposmod(clock*1.65+i*.34,1.)
		var gota:=origen.lerp(punto,u*u)
		draw_line(origen,gota,Color("ba341e",.92*caudal),3.2,true)
		draw_line(gota,gota-Vector2(0,9.),Color("ffcd89",.78*caudal),1.5,true)
		draw_circle(gota,4.5,Color("f89547",caudal))
		draw_circle(gota+Vector2(-1,-1),1.3,Color("fff1c0",caudal))

func derrame():
	var t:=age/duration
	if t<.61:return
	var borde:=ancla+Vector2(-55.,0).rotated(giro)*escala
	var grosor:=.38 if roto else (1. if fuerte else .66)
	var suelo:=feet().y-8.
	var x0:=feet().x-346.*escala
	var charco:=Vector2(x0,suelo)
	var vaciado:=smoothstep(.61,.76,t)*(1.-smoothstep(.96,1.12,t))
	var llegada:=clampf((t-.61)/.14,0.,1.)
	var cola:=smoothstep(1.,1.14,t)
	# Cortina de líquido que se ensancha en el labio y se estrecha al caer.
	if llegada>cola:
		for j in 7:
			var ruta:=PackedVector2Array()
			var lado:float=(j-3)*grosor
			for i in 21:
				var u:=lerpf(cola,llegada,i/20.)
				var p:=Vector2(lerpf(borde.x,charco.x,u),lerpf(borde.y,suelo,u*u))
				p.x+=lado*(4.+5.*(1.-u)+u*u*6.)*vaciado+4.*sin(19.*u-age*29.+j)*u
				p.y+=lado*2.*(1.-u)+sin(j*12.3+age*36.)*12.*(1.-llegada+cola)
				ruta.append(p)
			var color:Color=[Color("511523"),Color("98212a"),Color("de5233"),Color("71101c"),Color("b72a22"),Color("faad61"),Color("661119")][j]
			draw_polyline(ruta,color,(3. if j==5 else 10.)*grosor,true)
	if t<.75:return
	var tiempo:=age-duration*.75
	var frente:=clampf((t-.75)*4.,0.,1.)
	var resto:=1.-smoothstep(.09,.41,age-duration)
	var largo:float=charco.x-destino.x
	var distancia:=frente*largo
	var ola:=PackedVector2Array()
	var luces:=PackedVector2Array()
	for i in 81:
		var x:=i/80.*distancia
		var tramo:=distancia-x
		var cresta:=exp(-pow((tramo-39.)/49.,2.))
		var h:=grosor*resto*(10.+3.*sin(x*.076+age*41.)+4.*sin(x*.025-age*13.)+cresta*(97.+11.*cos(x*.19)))
		h*=smoothstep(0.,32.,tramo)
		var p:=charco-Vector2(x,h)
		ola.append(p)
		luces.append(p+Vector2(0,4.*sin(x*.13+age*8.)))
		if i%3==0 and cresta>.1:
			draw_circle(p+Vector2(-19.,-absf(sin(i*4.+age*11.))*43.*cresta),3.+i%4,Color("fd9650",resto))
	if distancia>2. and resto>.01:
		var labio:=charco-Vector2(distancia,0.)
		for j in 3:
			var r:=Vector2(32.+j*13.,5.+j*2.)
			draw_set_transform(labio+Vector2(21.*j,3.),0.,Vector2(1.,r.y/r.x))
			draw_circle(Vector2.ZERO,r.x,Color("4f121c",.65*resto))
		draw_set_transform(Vector2.ZERO)
		for j in 21:
			var x:=distancia*j/20.
			ola.append(charco+Vector2(x-distancia,8.+5.*sin(j*7.6+age*9.)+2.*cos(j*2.)))
		draw_colored_polygon(ola,Color("71131e",resto*.89))
		draw_polyline(luces,Color("471226",resto),8.,true)
		draw_polyline(luces,Color("c33e2c",resto),4.,true)
		for j in 3:
			var veta:=PackedVector2Array()
			for k in 23:
				var p:=ola[54+k]
				veta.append(Vector2(p.x+sin(k*.38+j)*4.,lerpf(suelo,p.y,.26+.22*j)))
			draw_polyline(veta,Color("cc5835",.69*resto),1.9,true)
		draw_polyline(luces,Color("ffe399",resto*.76),1.65,true)
	salpicadura(charco,tiempo,grosor,true)
	salpicadura(destino,age-duration,grosor,true)

func losa(pie:Vector2,t:float):
	if t<0.:return
	var suelo:=Vector2(ancla.x,pie.y-5.)
	var vigor:=.64 if roto else (1. if fuerte else .79)
	salpicadura(suelo,t,vigor,false)
	var u:=clampf(t/(duration*.29),0.,1.)
	var frente:=suelo.lerp(destino,u)
	var fade:=1.-smoothstep(duration,duration+.29,age)
	for i in 3:
		draw_set_transform(suelo,0.,Vector2(1,.14))
		draw_arc(Vector2.ZERO,25.+t*(443.+i*100.),0.,TAU,56,Color("d89961",fade*.45),3.,true)
		draw_set_transform(Vector2.ZERO)
	for j in 22:
		var x:=j*39.
		if x>suelo.x-frente.x:break
		var p:=suelo+Vector2(-x,9.*sin(j*3.7))
		var h:=maxf(0.,1.-absf(p.x-frente.x)/238.)*vigor*fade
		draw_line(p,p+Vector2(-39.,9.*sin((j+1)*3.7)-9.*sin(j*3.7)),Color("e8b569",fade*.78),2.6,true)
		if h<.01:continue
		var punta:=p+Vector2(-29.,-h*(42.+j%4*18.))
		draw_colored_polygon(PackedVector2Array([p+Vector2(-23,0),p+Vector2(18,1),punta]),Color("372422",fade))
		draw_line(p+Vector2(-23,0),punta,Color("ffd18d",fade),2.4,true)
	salpicadura(destino,age-duration,vigor,false)

func salpicadura(p:Vector2,t:float,k:float,liquido:bool):
	if t<0. or t>.43:return
	var fade:=1.-smoothstep(.13,.43,t)
	for i in 28:
		var vel:=Vector2.from_angle(PI+.08+i*.109)*(170.+(i*137)%430)*k
		var punto:=p+vel*t+Vector2(0,775.*t*t)
		var v:=(vel+Vector2(0,1550.*t))*.026
		var tono:=Color("ed783c" if liquido else "e3b276",fade)
		draw_line(punto,punto-v,tono,2.6,true)
		if liquido:draw_circle(punto,2.+i%4,tono)
		else:draw_rect(Rect2(punto,Vector2(5+i%7,4+i%5)),Color("382320",fade))
