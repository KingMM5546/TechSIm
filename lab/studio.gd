extends Control

func open(g):
	g.page("Products","Design station")
	g.cancel_button()
	queue_free()

func open_shipping(g):
	open(g)
