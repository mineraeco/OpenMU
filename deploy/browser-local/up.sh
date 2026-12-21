#!/bin/sh
set -eu
cd "$(dirname "$0")"

if [ ! -e .env ]; then
    # Publish the complete file at once. Concurrent starts use the same secrets.
    umask 077
    secrets=$(mktemp .env.XXXXXX)
    trap 'rm -f "$secrets"' EXIT
    for key in DB_ADMIN_PW MARKETPLACE_ESCROW_SECRET MARKETPLACE_TICKET_SECRET; do
        value=$(openssl rand -hex 32)
        printf '%s=%s\n' "$key" "$value" >> "$secrets"
    done
    ln "$secrets" .env || test -f .env
    rm -f "$secrets"
    trap - EXIT
fi

if [ ! -e .env.register ]; then
    umask 077
    secrets=$(mktemp .env.register.XXXXXX)
    trap 'rm -f "$secrets"' EXIT
    password=$(openssl rand -hex 32)
    printf 'PGPASSWORD=%s\n' "$password" > "$secrets"
    ln "$secrets" .env.register || test -f .env.register
    rm -f "$secrets"
    trap - EXIT
fi

if [ ! -e .env.cp ]; then
    umask 077
    secrets=$(mktemp .env.cp.XXXXXX)
    trap 'rm -f "$secrets"' EXIT
    printf 'CP_DB_PASSWORD=%s\n' "$(openssl rand -hex 32)" > "$secrets"
    ln "$secrets" .env.cp || test -f .env.cp
    rm -f "$secrets"
    trap - EXIT
fi

docker compose up -d --build

# Both listeners open after the first-run schema and Season 6 data are ready.
wait_for_game() {
    attempt=0
    until docker compose exec -T game sh -c 'nc -z -w 1 127.0.0.1 44405 && nc -z -w 1 127.0.0.1 45901' >/dev/null 2>&1; do
        attempt=$((attempt + 1))
        if [ "$attempt" -ge 120 ]; then
            echo "OpenMU has not opened its game ports. Check docker compose logs game." >&2
            exit 1
        fi
        sleep 3
    done
}

wait_for_game
. ./.env.register
export REGISTER_DB_PASSWORD="$PGPASSWORD"
docker compose exec -T -e REGISTER_DB_PASSWORD database psql -X -v ON_ERROR_STOP=1 -U postgres -d openmu < register-account.sql
if [ -f quest-test-points.sql ]; then
    docker compose exec -T database psql -X -v ON_ERROR_STOP=1 -U postgres -d openmu < quest-test-points.sql
fi
docker compose exec -T database psql -X -v ON_ERROR_STOP=1 -U postgres -d openmu < guild-recruitment.sql
rules_changed=$(docker compose exec -T database psql -XqAt -v ON_ERROR_STOP=1 -U postgres -d openmu < mekkamu-rules.sql)
hunting_changed=$(docker compose exec -T database psql -XqAt -v ON_ERROR_STOP=1 -U postgres -d openmu < mekkamu-hunting.sql)
docker compose exec -T database psql -Xq -v ON_ERROR_STOP=1 -U postgres -d openmu < mekkamu-playtime.sql
docker compose exec -T database psql -Xq -v ON_ERROR_STOP=1 -U postgres -d openmu < mekkamu-ranking.sql
. ./.env.cp
export CP_DB_PASSWORD
docker compose exec -T -e CP_DB_PASSWORD database psql -Xq -v ON_ERROR_STOP=1 -U postgres -d openmu < combat-power.sql
docker compose --profile combat-power up -d --build combat-power
changed=$(docker compose exec -T database psql -XAt -v ON_ERROR_STOP=1 -U postgres -d openmu < competitive-event-schedule.sql)
potions_changed=$(docker compose exec -T database psql -XAt -v ON_ERROR_STOP=1 -U postgres -d openmu < potion-stacks.sql)
warps_changed=$(docker compose exec -T database psql -XAt -v ON_ERROR_STOP=1 -U postgres -d openmu < browser-warps.sql)
lahap_changed=$(docker compose exec -T database psql -XAt -v ON_ERROR_STOP=1 -U postgres -d openmu < lahap-spawns.sql)
arena_changed=$(docker compose exec -T database psql -XqAt -v ON_ERROR_STOP=1 -v manifest="$(cat server.json)" -U postgres -d openmu < arena-entrances.sql)
spots_added=$(docker compose exec -T database psql -XAt -v ON_ERROR_STOP=1 -U postgres -d openmu < hunting-spots.sql)
speed_changed=$(docker compose exec -T database psql -XAt -v ON_ERROR_STOP=1 -U postgres -d openmu < attack-speed.sql)
agility_changed=$(docker compose exec -T database psql -XqAt -v ON_ERROR_STOP=1 -U postgres -d openmu < agility-defense.sql)
items_changed=$(docker compose exec -T database psql -XqAt -v ON_ERROR_STOP=1 -U postgres -d openmu < mekkamu-items.sql)
world_changed=$(docker compose exec -T database psql -XqAt -v ON_ERROR_STOP=1 -U postgres -d openmu < mekkamu-world.sql)
tower_changed=$(docker compose exec -T database psql -XqAt -v ON_ERROR_STOP=1 -U postgres -d openmu < mekkamu-tower.sql)
coliseum_changed=$(docker compose exec -T database psql -XqAt -v ON_ERROR_STOP=1 -U postgres -d openmu < mekkamu-coliseum.sql)
santa_changed=$(docker compose exec -T database psql -XqAt -v ON_ERROR_STOP=1 -U postgres -d openmu < mekkamu-santa.sql)
docker compose exec -T database psql -Xq -v ON_ERROR_STOP=1 -U postgres -d openmu < mekkamu-achievements.sql
casino_changed=$(docker compose exec -T database psql -XqAt -v ON_ERROR_STOP=1 -U postgres -d openmu < mekkamu-casino.sql)
stats_changed=$(docker compose exec -T database psql -XqAt -v ON_ERROR_STOP=1 -U postgres -d openmu < mekkamu-stats.sql)
bicho_changed=$(docker compose exec -T database psql -XqAt -v ON_ERROR_STOP=1 -U postgres -d openmu < mekkamu-bicho.sql)
shop_changed=$(docker compose exec -T database psql -XqAt -v ON_ERROR_STOP=1 -U postgres -d openmu < mekkamu-shop.sql)
dye_changed=$(docker compose exec -T database psql -XqAt -v ON_ERROR_STOP=1 -U postgres -d openmu < mekkamu-dye.sql)
loan_changed=$(docker compose exec -T database psql -XqAt -v ON_ERROR_STOP=1 -U postgres -d openmu < mekkamu-loan.sql)
vault_tabs_changed=$(docker compose exec -T database psql -XqAt -v ON_ERROR_STOP=1 -U postgres -d openmu < mekkamu-vault-tabs.sql)
gens_changed=$(docker compose exec -T database psql -XqAt -v ON_ERROR_STOP=1 -U postgres -d openmu < mekkamu-gens.sql)
summons_changed=$(docker compose exec -T database psql -XqAt -v ON_ERROR_STOP=1 -U postgres -d openmu < mekkamu-summons.sql)
if [ "$hunting_changed" = "1" ] || [ "$rules_changed" = "1" ] || [ "$arena_changed" -gt 0 ] || [ "$spots_added" -gt 0 ] || [ "$speed_changed" -gt 0 ] || [ "$agility_changed" -gt 0 ] || [ "$items_changed" -gt 0 ] || [ "$world_changed" -gt 0 ] || [ "$tower_changed" -gt 0 ] || [ "$coliseum_changed" -gt 0 ] || [ "$santa_changed" -gt 0 ] || [ "$gens_changed" -gt 0 ] || [ "$summons_changed" -gt 0 ] || [ "$casino_changed" -gt 0 ] || [ "$stats_changed" -gt 0 ] || [ "$bicho_changed" -gt 0 ] || [ "$shop_changed" -gt 0 ] || [ "$dye_changed" -gt 0 ] || [ "$loan_changed" -gt 0 ] || [ "$vault_tabs_changed" -gt 0 ] || [ "$changed" -gt 0 ] || [ "$potions_changed" -gt 0 ] || [ "$warps_changed" -gt 0 ] || [ "$lahap_changed" -gt 0 ]; then
    docker compose up -d --no-build --no-deps --force-recreate game proxy marketplace
    wait_for_game
fi
docker compose exec -T database psql -v ON_ERROR_STOP=1 -U postgres -d openmu < market-reader.sql
