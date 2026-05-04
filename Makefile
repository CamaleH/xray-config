XRAY_CONFIG_HOME ?= .config/xray
PROFILES := $(shell jsonnet -S $(XRAY_CONFIG_HOME)/jsonnet/profile-names.jsonnet)
BUILD_DIR ?= $(XRAY_CONFIG_HOME)/build

.PHONY: all clean validate $(PROFILES)

all: clean $(PROFILES)

$(PROFILES):
	@mkdir -p $(BUILD_DIR)
	jsonnet --ext-str profile=$@ $(XRAY_CONFIG_HOME)/jsonnet/main.jsonnet > $(BUILD_DIR)/config-$@.json

validate:
	@for profile in $(PROFILES); do \
		jsonnet --ext-str profile=$$profile $(XRAY_CONFIG_HOME)/jsonnet/main.jsonnet >/dev/null; \
	done

clean:
	rm -rf $(BUILD_DIR)
