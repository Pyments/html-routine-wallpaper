# Compila o rotina-live-qt (Qt 6 WebEngine + layer-shell-qt).
# Arch: sudo pacman -S qt6-webengine layer-shell-qt
CXX      ?= g++
PKGS      = Qt6WebEngineQuick Qt6Quick Qt6Qml Qt6Gui Qt6Core
CXXFLAGS += -std=c++17 -O2 -fPIC $(shell pkg-config --cflags $(PKGS)) -I/usr/include/LayerShellQt
LDLIBS   += $(shell pkg-config --libs $(PKGS)) -lLayerShellQtInterface

bin/rotina-live-qt: src/rotina-live-qt.cpp
	$(CXX) $(CXXFLAGS) $< -o $@ $(LDFLAGS) $(LDLIBS)

clean:
	rm -f bin/rotina-live-qt

.PHONY: clean
