.PHONY: build run clean app

build:
	swiftc -o ClockOverlay main.swift -framework AppKit

app: clean
	./build.sh

run: build
	./ClockOverlay

clean:
	rm -rf ClockOverlay.app ClockOverlay

