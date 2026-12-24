extends RefCounted
## Tira o ronco grave (abaixo de 150 Hz) e o chiado agudo (acima de 3500 Hz).
## Sao tres filtros de segunda ordem em sequencia, com memoria entre os blocos.

const GRAVE_HZ := 150.0
const AGUDO_HZ := 3500.0

var _c := PackedFloat64Array()
var _m := PackedFloat64Array()


func _init(taxa: float) -> void:
	var agudo := minf(AGUDO_HZ, taxa * 0.42)
	_c.append_array(_passa_alta(GRAVE_HZ, 0.7071, taxa))
	_c.append_array(_passa_baixa(agudo, 0.5412, taxa))
	_c.append_array(_passa_baixa(agudo, 1.3066, taxa))
	_m.resize(6)


func passar(x: PackedFloat32Array) -> PackedFloat32Array:
	var y := PackedFloat32Array()
	y.resize(x.size())
	var a0 := _c[0]; var a1 := _c[1]; var a2 := _c[2]; var a3 := _c[3]; var a4 := _c[4]
	var b0 := _c[5]; var b1 := _c[6]; var b2 := _c[7]; var b3 := _c[8]; var b4 := _c[9]
	var c0 := _c[10]; var c1 := _c[11]; var c2 := _c[12]; var c3 := _c[13]; var c4 := _c[14]
	var m0 := _m[0]; var m1 := _m[1]; var m2 := _m[2]; var m3 := _m[3]; var m4 := _m[4]; var m5 := _m[5]
	for i in x.size():
		var v := x[i]
		var p := a0 * v + m0
		m0 = a1 * v - a3 * p + m1
		m1 = a2 * v - a4 * p
		var q := b0 * p + m2
		m2 = b1 * p - b3 * q + m3
		m3 = b2 * p - b4 * q
		var r := c0 * q + m4
		m4 = c1 * q - c3 * r + m5
		m5 = c2 * q - c4 * r
		y[i] = r
	_m[0] = m0; _m[1] = m1; _m[2] = m2; _m[3] = m3; _m[4] = m4; _m[5] = m5
	return y


static func _passa_baixa(hz: float, q: float, taxa: float) -> PackedFloat64Array:
	var w := TAU * hz / taxa
	var al := sin(w) / (2.0 * q)
	var c := cos(w)
	var a := 1.0 + al
	return [(1.0 - c) / 2.0 / a, (1.0 - c) / a, (1.0 - c) / 2.0 / a, -2.0 * c / a, (1.0 - al) / a]


static func _passa_alta(hz: float, q: float, taxa: float) -> PackedFloat64Array:
	var w := TAU * hz / taxa
	var al := sin(w) / (2.0 * q)
	var c := cos(w)
	var a := 1.0 + al
	return [(1.0 + c) / 2.0 / a, -(1.0 + c) / a, (1.0 + c) / 2.0 / a, -2.0 * c / a, (1.0 - al) / a]
