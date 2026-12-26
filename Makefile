TARGET = BO3MacFix.dylib

DEBUG   ?= 0
ARCH    ?= x86_64
SDK     ?= macosx
OSXVER  ?= 10.13

SYSROOT  := $(shell xcrun --sdk $(SDK) --show-sdk-path)
ifeq ($(SYSROOT),)
$(error Could not find SDK "$(SDK)")
endif
CLANG    := clang
CC       := $(CLANG) -isysroot $(SYSROOT) -arch $(ARCH) -mmacosx-version-min=$(OSXVER)

CFLAGS  = -O1 -Wall -g -I include/ -I src/ -fvisibility=hidden
LDFLAGS = -shared -Wl,-undefined -Wl,dynamic_lookup -Llib -ldobby

FRAMEWORKS = -framework CoreFoundation -framework IOKit

SOURCES = source/bo3macfix.c source/bo3macnative.m source/utilities.c source/steam.c source/exports.c source/t7patch.c

.PHONY: all app test clean

all: $(TARGET)

$(TARGET): $(SOURCES) $(wildcard source/*.h)
	$(CC) $(CFLAGS) $(FRAMEWORKS) $(DEFINES) $(LDFLAGS) -o $@ $(SOURCES)

test:
	$(CLANG) -Wall -Wextra -g -fsanitize=address,undefined -o t7patch_test tests/t7patch_test.c source/t7patch.c
	./t7patch_test
	$(CLANG) -Wall -g -fsanitize=address,undefined -o steam_test tests/steam_test.c source/steam.c
	./steam_test

# assembled in a temporary folder, because codesign rejects the attributes that synced folders add
app: $(TARGET)
	set -e; stage=$$(mktemp -d); app=$$stage/T7Patch.app; \
	mkdir -p $$app/Contents/MacOS $$app/Contents/Resources; \
	$(CLANG) -isysroot $(SYSROOT) -arch arm64 -arch x86_64 -mmacosx-version-min=11.0 -fobjc-arc -Wall -O2 -framework Cocoa -o $$app/Contents/MacOS/T7Patch app/main.m; \
	cp app/Info.plist $$app/Contents/; \
	cp $(TARGET) LICENSE.txt $$app/Contents/Resources/; \
	strip -S $$app/Contents/Resources/$(TARGET); \
	xattr -cr $$app; \
	codesign --force --sign - $$app/Contents/Resources/$(TARGET); \
	codesign --force --sign - $$app; \
	codesign --verify --strict $$app; \
	ditto -c -k --keepParent $$app T7Patch.zip; \
	rm -rf -- $$stage

clean:
	rm -rf -- $(TARGET) T7Patch.zip t7patch_test t7patch_test.dSYM steam_test steam_test.dSYM
