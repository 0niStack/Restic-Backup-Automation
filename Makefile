SHELL := /bin/bash
COMPOSE ?= docker compose
SNAP ?= latest
TARGET ?= ./restore

.PHONY: help env install-restic up down logs init backup snapshots ls restore mount find forget stats check test timer-install timer-status timer-logs clean

help:
	@echo "Setup:    make env | install-restic | up | init"
	@echo "Daily:    make backup | snapshots | ls SNAP=<id> | restore SNAP=<id> TARGET=<dir> | find NAME=<file>"
	@echo "Retention: make forget | check | stats"
	@echo "Test:     make test"
	@echo "Schedule: sudo make timer-install | timer-status | timer-logs"
	@echo "Cleanup:  make down | clean"

env:
	@[ -f .env ] || { cp .env.example .env; echo "Created .env - edit the passwords!"; }

install-restic:
	./scripts/00-install-restic.sh

up: env
	$(COMPOSE) --env-file .env up -d
	@echo "RustFS API: http://localhost:9000  Console: http://localhost:9001"

down:
	$(COMPOSE) --env-file .env down

logs:
	$(COMPOSE) --env-file .env logs -f rustfs

init:
	./scripts/01-init.sh

backup:
	./scripts/02-backup.sh

snapshots:
	@set -a; source .env; set +a; restic snapshots

ls:
	@set -a; source .env; set +a; restic ls $(SNAP)

restore:
	./scripts/03-restore.sh $(SNAP) $(TARGET)

mount:
	@mkdir -p ./mnt; set -a; source .env; set +a; restic mount ./mnt

find:
	@set -a; source .env; set +a; restic find $(NAME)

forget:
	./scripts/05-forget.sh

stats:
	@set -a; source .env; set +a; restic stats

check:
	@set -a; source .env; set +a; restic check

test:
	./scripts/04-test.sh

timer-install:
	./scripts/07-install-timer.sh

timer-status:
	systemctl list-timers restic-backup.timer --no-pager
	systemctl status restic-backup.service --no-pager || true

timer-logs:
	journalctl -u restic-backup.service -n 100 --no-pager

clean:
	rm -rf restore mnt
