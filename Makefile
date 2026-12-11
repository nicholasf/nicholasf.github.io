.PHONY: start serve-network

PORT ?= 1313
LAN_IP := $(shell ip -4 -o route get 1.1.1.1 2>/dev/null | awk '{for (i=1; i<NF; i++) if ($$i == "src") print $$(i+1)}')
TS_IP := $(shell tailscale ip -4 2>/dev/null)
TS_NAME := $(shell hostname -s)

start:
	hugo server -D

# Serve on all interfaces so the site is reachable on the LAN and over Tailscale.
# baseURL "/" keeps links relative, so they work from whichever address you use.
serve-network:
	@echo "LAN:       http://$(LAN_IP):$(PORT)/"
	@echo "Tailscale: http://$(TS_NAME):$(PORT)/  (http://$(TS_IP):$(PORT)/)"
	hugo server -D --bind 0.0.0.0 --port $(PORT) --baseURL / --appendPort=false --liveReloadPort $(PORT)
