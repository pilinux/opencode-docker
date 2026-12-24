# OpenCode Docker

This repository provides a Docker image for running [OpenCode](https://github.com/anomalyco/opencode).
The image is automatically built and updated via GitHub Actions whenever a new release of OpenCode is published.

Published images are available on GitHub Container Registry at `ghcr.io/pilinux/opencode`,
tagged with the corresponding OpenCode version (e.g., `ghcr.io/pilinux/opencode:2.6.7`) and `latest`.

Both OpenCode v1 and v2 are built. `latest` always points to the newest v2 release,
while v1 releases keep receiving their version tags only (e.g., `ghcr.io/pilinux/opencode:1.19.6`).
To stay on v1, pin a `1.x.y` tag instead of using `latest`.

List of available versions can be found on the [GitHub Container Registry page](https://github.com/pilinux/opencode-docker/pkgs/container/opencode).

## Prerequisites

- Docker
- Docker Compose

## Usage

You can run the OpenCode server using the provided `docker-compose.yml`:

```bash
docker compose up -d
```

The container runs `opencode serve --hostname 0.0.0.0 --port 4096` by default and exposes port `4096`,
so the OpenCode web interface is available on `http://localhost:4096`.
To use different serve options, override the command (for example with `command:` in Compose).

## Configuration

### Build Arguments

`OPENCODE_VERSION`, `OPENCODE_UID`, and `OPENCODE_GID` are **build-time** arguments, not runtime environment variables:

- `OPENCODE_VERSION` - OpenCode version to install (default: `2.6.7`; `latest` is also supported).
  `0.*` and `1.*` install `opencode-ai`, while `latest` and `2.*` install `@opencode/cli`.
  Other major versions are rejected, and the installed version is verified against the requested one (unless `latest`).
- `OPENCODE_UID` - UID of the `opencode` user in the image (default: `1000`).
- `OPENCODE_GID` - GID of the `opencode` group in the image (default: `1000`).

Both `OPENCODE_UID` and `OPENCODE_GID` must be numeric and non-zero, and must not collide with an
existing UID/GID in the base image.

### User and Group IDs

The container starts directly as the non-root `opencode` user (`HOME=/home/opencode`) with the
UID/GID baked into the image (default `1000:1000`). The entrypoint only verifies that the execution
identity matches `OPENCODE_UID`/`OPENCODE_GID` and that `$HOME` is a writable directory, then runs
the container command. OpenCode is never run as root, and no runtime user remapping or `chown` takes place.

Because the container does not change ownership at startup, host directories bind-mounted into
`/home/opencode` must already be writable by the image's UID/GID. By default, make `./data` owned by
`1000:1000` on the host:

```bash
sudo chown -R 1000:1000 ./data
```

If your host user has a different UID/GID, rebuild the image with matching values instead of setting
`user:` at runtime (the entrypoint rejects an identity that differs from the build arguments):

```bash
docker build \
  --build-arg OPENCODE_UID="$(id -u)" \
  --build-arg OPENCODE_GID="$(id -g)" \
  -t opencode:local .
```

Notes:

- Earlier images started as root and used the runtime `PUID`/`PGID` variables to remap the user and
  fix ownership of mounted directories. `PUID`/`PGID` are no longer read; remove them from your
  Compose configuration and `.env`.
- Legacy images (before `PUID`/`PGID` was introduced) ran as UID/GID `1001`. If you have existing
  `./data` files owned by `1001:1001`, either re-own them to `1000:1000` or rebuild with
  `--build-arg OPENCODE_UID=1001 --build-arg OPENCODE_GID=1001`.

### Environment Variables

- `TZ` - Timezone setting
- `OPENCODE_SERVER_USERNAME` - Server username (v1 only; v2 always uses `opencode`)
- `OPENCODE_SERVER_PASSWORD` - Server password (v2 generates a random one and prints it to the logs if unset)

### Volumes

For persistent data and configuration, the following volumes can be mounted:

- `./data/share:/home/opencode/.local/share/opencode` - For shared data, including `auth.json` for LLM provider pre-configuration
- `./data/state:/home/opencode/.local/state/opencode`
- `./data/config:/home/opencode/.config/opencode` - For configuration files, including `opencode.json` for OpenCode pre-configuration
- `./data/cache:/home/opencode/.cache/opencode` - For cached data

The image's working directory is `/workspaces`; mount your projects there if you want OpenCode to access them.

### LLM Provider Authentication

To authenticate with LLM providers, you can create an `auth.json` file in the `/home/opencode/.local/share/opencode` directory with the following structure:

```json
{
  "github-copilot": {
    "type": "oauth",
    "access": "",
    "refresh": "",
    "expires": 0
  }
}
```

### LLM Provider Configuration

`opencode.json` can be used and saved to the `/home/opencode/.config/opencode` directory to pre-configure LLM providers.
For example, to whitelist specific models for the GitHub Copilot provider, you can use the following configuration:

```json
{
  "$schema": "https://opencode.ai/config.json",
  "model": "github-copilot/gpt-5-mini",
  "provider": {
    "github-copilot": {
      "whitelist": ["gpt-5-mini", "gpt-4.1"]
    }
  }
}
```

## Building

The Docker image is built for both `linux/amd64` and `linux/arm64` architectures.
Images are automatically pushed to GitHub Container Registry (`ghcr.io/pilinux/opencode`) with version tags matching OpenCode releases and a `latest` tag for the most recent v2 release.

To build locally with a specific version or UID/GID, pass the corresponding build arguments:

```bash
docker build \
  --build-arg OPENCODE_VERSION=2.6.7 \
  --build-arg OPENCODE_UID=1000 \
  --build-arg OPENCODE_GID=1000 \
  -t opencode:local .
```

## Contributing

Feel free to open issues or submit pull requests for improvements to the Docker setup.

## License

Released under the [MIT license](LICENSE).

## Disclaimer

This repository is not affiliated with the OpenCode project. It is an independent effort to provide a Docker image for OpenCode users.
The OpenCode project is developed and maintained by the Anomaly team.
For any issues or contributions related to OpenCode itself, please refer to the [OpenCode repository](https://github.com/anomalyco/opencode).
