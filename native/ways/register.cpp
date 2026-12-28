#include "walk.h"
#include <gdextension_interface.h>
#include <godot_cpp/godot.hpp>
using namespace godot;

static void up(ModuleInitializationLevel l) {
	if (l != MODULE_INITIALIZATION_LEVEL_SCENE) return;
	GDREGISTER_CLASS(RioWorld);
	GDREGISTER_CLASS(RioWalk);
}
static void down(ModuleInitializationLevel) {}

extern "C" GDExtensionBool GDE_EXPORT rio_ways_init(GDExtensionInterfaceGetProcAddress get, GDExtensionClassLibraryPtr lib, GDExtensionInitialization *init) {
	GDExtensionBinding::InitObject obj(get, lib, init);
	obj.register_initializer(up);
	obj.register_terminator(down);
	obj.set_minimum_library_initialization_level(MODULE_INITIALIZATION_LEVEL_SCENE);
	return obj.init();
}
