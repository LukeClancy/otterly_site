# Docker Server

`vm/utils/` holds the generic scripts. Everything project-specific lives next
to them in `vm/`:

```
vm/
  utils/              shared scripts, see below
  README.md           this file
  vm.conf             serve_app(), test_app()
  Dockerfile          stages: base -> development / production / etc.
  docker-compose.yaml + docker-compose.{development,production}.yaml
  docker-compose.config.yaml  standalone project that runs compose_config
  creds/{shared,development,test,production,other}.enc.yaml
  env/                decrypted creds, written by compose_config. Dont commit / put into an image.
  .env                compose configuration. Written by Komodo in production.
```

## Scripts

All anchor at the project root, so they work from anywhere.

- `compose_config <env>`
  runs on: docker-compose.config.yaml / sops.Dockerfile service. Should run before the main compose project.

  Mounts the repo and using `$SOPS_AGE_KEY_FILE` or `$SOPS_AGE_KEY`, it decrypts source code files for use.

  - For yaml credentials in vm/creds (`creds/<filename>.enc.yaml`) it decrypts them into vm/env (`env/<filename>`). vm/env must be in the `.gitignore`. yaml credentials support the keyword shared and a groupname. So you can have pg_shared / pg_development / pg_production as well. In addition, it converts credentials to an environment variable format (see parse_yaml).
  - For encrypted files in vm (`vm/<filename>.enc`) it decrypts them to a file without the extension (`vm/<filename>`). 1. Only production keys are currently used for this, but you can modify in .sops.yaml. 2. This will (likely) fail unless `vm/<filename>` is in .gitignore (don't rely on that, actually add it please)
- `serve <env>`
  runs on: the project dockerfile, basically just calls the custom-per-project `serve_app` from vm.conf in a consistent manner. In development it also kicks off `ai_setup` in the background.
- `ai_setup`
  runs on: container, development only. Fetches dedoc docsets into `$DEDOC_HOME` (host `~/.dedoc`) and example apps into `/example-apps` for the agent to reference.
- `test`
  runs on: the host. Decrypts creds, then starts a container for testing. Calls `test_app` from vm.conf.
- `check_sops_creds`
  runs on: the host / debugging. Debugging script for checking sops creds.
- `get_private_key <env>`
  runs on: host / compose_config. finds the key in your keys.txt that opens `<env>`. Uses `$SOPS_AGE_KEY` instead if set.
- `parse_yaml`
  runs on: host / compose_config. Decrypted yaml -> `KEY="value"` lines.
- `unroot_files`
  runs on: host / maintainance. Still don't run container as user. chowns the repo back to you after a container wrote files as root. Needs sudo.

The app mounts `vm/env/<env>` at runtime, not at buildtime (eg. phoenix `config/runtime.exs`). You can also use one of these files for, as an example, database environment variables. `vm/<filename>.enc` are more for encrypting production config setup or anything else needed.

## Day-to-day Work

Goals:
1. To not have to install anything locally on your computer other than docker and the credential software (sops + age). All development and tests go through docker.
2. Platform for future growth: sops has capabilities to integrate with external authentication sites.
3. Plugin to caddy: Have caddy on a server handling network traffic. See [this guide](https://github.com/DoTheEvo/selfhosted-apps-docker/tree/master/caddy_v2).
4. Github: actions and AI involvment in the development process.
5. Komodo DevOps for CI/CD.

### Development vs production

- **development**: the repo is bind mounted to `/app`, so edits show up live. `serve_app` runs setup on boot. Credentials are decrypted by the devcontainer's `initializeCommand`, which runs `docker-compose.config.yaml` on the host before the containers start. Read the devcontainer, there is quite a bit of plugin and claude related work as well. See .github for the currently defined webhooks.
- **production**: the repo is copied into the image and setup + compile run at build time. Only `vm/env` is mounted (read only). Code changes need a rebuild, a restart is not enough.

### Getting Started

0. first install sops / age and start the `Creating your own key` process below.
1. install docker with the compose, then start it, and switch it to rootless (see below). eg. on arch: `sudo pacman -S docker docker-compose && sudo systemctl enable --now docker`. Check with `docker compose version`.
   - add yourself to the docker group so vs-code can reach it: `sudo usermod -aG docker $USER`, then log out and in.
   - don't use docker desktop. It runs its own daemon inside a VM, and there are weird performance and compat issues. On windows maybe idk.
2. add the "Remote Development" extension to vs-code
3. finish the `Creating your own key` process
4. ctrl+shift+p -> open in remote container

### Rootless docker

Run docker in [rootless mode](https://docs.docker.com/engine/security/rootless/).
Without it the devcontainer writes every file it touches as root, which is majorly
annoying (and probably insecure). Rootless maps the container's root to your own
uid, so bind-mounted files come out owned by you.

0. before switching, dump any containers, images or volumes you still need. The
   rootless daemon has its own store, nothing carries over.
1. follow the install steps on the rootless mode page linked above
2. keep the daemon running while you are logged out (for a long-running ai):
   `sudo loginctl enable-linger $USER`
3. confirm it took: `docker context show` should say `rootless`
4. reset the files rootful docker left behind, otherwise the container can no
   longer write them: `sudo chown -R $USER:$USER ~/Projects ~/.dedoc ~/.claude`
5. rebuild the container

Note the install script refuses to run while rootful docker is reachable. Stop
`docker.service` and `docker.socket`, and delete the leftover `/var/run/docker.sock`
if it is still there. `sudo systemctl disable docker.service` keeps it from coming
back on boot.

### Pushing to production

Deploys go through [Komodo](https://komo.do) as a stack on a git webhook. Push to the stack's branch and it redeploys. Stack setup:

- **Run directory**: `vm`, compose files `docker-compose.yaml` + `docker-compose.production.yaml`
- **Environment**: written to `vm/.env`. Mark anything secret as a Komodo secret so it is redacted from deploy logs.
- **Decrypt**: add SOPS_AGE_KEY into komodo stack
- **Pre deploy**: `git submodule update --recursive --checkout --init` then decrypt creds with
  `docker compose -f vm/docker-compose.config.yaml run --rm --build -e PROJECT_ENV=production composeconfig`
  (compose_config is no longer part of the main compose project)
- **Up extra args**: `--build`. Without it compose reuses the old image and the site never updates. Check the Compose Up stage in the deploy log ends in `up -d --build`.


## Credentials

The reason I chose [sops](https://getsops.io/docs/usage/key-management/#using-sops-yaml-conf-to-select-kms-pgp-for-new-files) is due to the fact it keeps yaml/json keys visible so you can see what changed in a PR. This process also removes credential encryption from the web framework and brings it up to a docker responsibility which is useful in its portability.

### Creating your own key

Credentials are encrypted with sops/[age](https://github.com/filosottile/age). Attempted PGP but gave up on that since it didn't work with the keymanager which is kind of the whole point.

```bash
# output folder matters
mkdir -p ~/.config/sops/age
age-keygen >> ~/.config/sops/age/keys.txt  # development
age-keygen >> ~/.config/sops/age/keys.txt  # production
```

Once you have completed the above, go to the project's `.sops.yaml` and add the public keys into the appropriate locations. Add yourself to the list as well so we can keep track of who owns what key. Push that sops.yaml up.

Then do `sops updatekeys vm/creds/*; sops updatekeys vm/*.enc` and check with `./vm/utils/check_sops_creds`.

### Revoking access to someone

Remove their public key from .sops.yaml and then regenerate the credentials (`sops updatekeys`), and rotate the secrets themselves. This won't revoke access to previous information they may already have.

### Editing credentials

```
  sops edit [file]
```

### Encryption/Decryption of a new file
 - `sops encrypt/decrypt -i [FILE]`

### Config

**(Things below here are mainly for initial setup or issues)**

See vm.conf. Example:

```
# called by vm/utils/serve inside the container. $1 is the project env.
# phoenix reads its own creds in config/runtime.exs.
serve_app() {
	case "$1" in
		development) export MIX_ENV=dev && mix setup ;;
		production) export MIX_ENV=prod ;;
		*) export MIX_ENV="$1" ;;
	esac
	mix phx.server
}

test_app(){
	docker compose -f vm/docker-compose.config.yaml run --rm --build -e PROJECT_ENV=development composeconfig
	docker compose -f vm/docker-compose.yaml -f vm/docker-compose.development.yaml run --rm --build otterly sh -c "mix deps.get && mix test"
}
```