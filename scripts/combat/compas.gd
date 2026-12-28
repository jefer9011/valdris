extends RefCounted
## Sólo controla el dibujo. Reserva el intervalo entre impactos para los
## cortes dobles y triples. La curva llega con velocidad continua a ambos lados.
static func pose(t:float, contacto:float, extra:float, peso:float)->float:
	t=clampf(t,0.,1.)
	var fin:=minf(contacto+extra,.99)
	if t<contacto:
		var u:=t/contacto
		return t-peso*contacto*u*pow(1.-u,2.)
	if t>fin:
		var u:=(t-fin)/(1.-fin)
		return t+.76*peso*(1.-fin)*u*u*(1.-u)
	return t
