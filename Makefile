NIXFMT_VERSION := v1.5.0
NIXFMT_SHA256 := aa029247ab89c897e2f3948463967553f902f86e86e3402fa28cb29c4a44f745
NIXFMT := .bin/nixfmt
NIX_FILES := $(shell git ls-files '*.nix')

.PHONY: fmt fmt-check

$(NIXFMT):
	mkdir -p .bin
	curl -fsSL -o $@.tmp https://github.com/NixOS/nixfmt/releases/download/$(NIXFMT_VERSION)/nixfmt
	echo "$(NIXFMT_SHA256)  $@.tmp" | sha256sum -c -
	chmod +x $@.tmp
	mv $@.tmp $@

fmt: $(NIXFMT)
	$(NIXFMT) $(NIX_FILES)

fmt-check: $(NIXFMT)
	$(NIXFMT) --check $(NIX_FILES)

version = $(shell sed -n 's/^$(1)=//p' versions.env)
export NIX_IMAGE ?= $(call version,NIX_IMAGE)
NIX_CORES ?= 2

# Same image as the builder stage; the volume keeps the store between runs.
NIX := docker run --rm -v thechat-nix:/nix -v "$(CURDIR)":/src -w /src $(NIX_IMAGE) \
	nix --extra-experimental-features 'nix-command flakes'

.PHONY: lock

lock:
	$(NIX) flake lock

IMAGE ?= thechat
GIT_COMMIT ?= $(shell git rev-parse HEAD)
GIT_SHA ?= $(shell git rev-parse --short=8 HEAD)
DOCKER_BUILD_FLAGS ?=
IMAGE_OUT := .image
# Changes with any pinned input, even when the Mattermost version does not.
DEPS_HASH ?= $(shell cat flake.lock versions.env | sha256sum | cut -c1-8)
DOCKER_BUILD := docker buildx build $(DOCKER_BUILD_FLAGS) -f build/Dockerfile \
	--build-arg NIX_IMAGE=$(NIX_IMAGE) --build-arg NIX_CORES=$(NIX_CORES)

.PHONY: image push

image:
	$(DOCKER_BUILD) --target version --output type=local,dest=$(IMAGE_OUT) .
	$(DOCKER_BUILD) --load \
		--build-arg MATTERMOST_VERSION=$$(cat $(IMAGE_OUT)/version) \
		--build-arg GIT_COMMIT=$(GIT_COMMIT) \
		-t $(IMAGE):$(GIT_SHA) .

push:
	set -e; v=$$(cat $(IMAGE_OUT)/version); for tag in $(GIT_SHA) $$v $$v-$(DEPS_HASH) latest; do \
		docker tag $(IMAGE):$(GIT_SHA) $(IMAGE):$$tag; \
		docker push $(IMAGE):$$tag; \
	done

export THECHAT_IMAGE ?= $(IMAGE):$(GIT_SHA)
export THECHAT_EXPECTED_VERSION ?= $(shell cat $(IMAGE_OUT)/version 2>/dev/null)
export BOARDS_VERSION ?= $(call version,BOARDS_VERSION)
SANITY := docker compose -p thechat-sanity -f docker-compose.yml -f docker-compose.sanity.yml

.PHONY: sanity
sanity:
	cd dev && $(SANITY) up --build --abort-on-container-exit --exit-code-from sanity sanity; \
		rc=$$?; $(SANITY) down -v; exit $$rc

.PHONY: sanity-upgrade
sanity-upgrade:
	FROM_IMAGE=$(FROM_IMAGE) scripts/sanity-upgrade.sh

BUILT := docker compose -p thechat-built -f docker-compose.yml -f docker-compose.built.yml

.PHONY: up down
up:
	cd dev && $(BUILT) up -d && set -a && { [ ! -f .env ] || . ./.env; } && set +a && \
	echo "TheChat   http://$$($(BUILT) port thechat 8065)  admin $${ADMIN_USERNAME:-admin} / $${ADMIN_PASSWORD:-TheChat-dev-1234!}" && \
	echo "MailHog   http://$$($(BUILT) port mailhog 8025)" && \
	echo "Postgres  $$($(BUILT) port postgres 5432)  db $${DB_NAME:-thechat}  user $${DB_USER:-thechat} / $${DB_PASSWORD:-thechat-dev-password}"

down:
	cd dev && $(BUILT) down
