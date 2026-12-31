extends RefCounted

func arcade(g):
	open(g)

func open(g):
	g.page("Rest corner","Furniture",1,480)
	g.ui.action("Back to garage",g.navigate(g.walk))
