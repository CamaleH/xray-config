# xray config profiles

This repository is laid out as XDG-style dotfiles:

- `.config/xray/`: Jsonnet sources, secrets templates, local secrets, and generated configs
- `.local/bin/xray_wrapper`: wrapper that renders a profile and feeds it to `xray run -config=stdin:`

After installing with GNU Stow, those paths map to `~/.config/xray` and `~/.local/bin/xray_wrapper`.
The `.stow-local-ignore` file keeps project-only files such as `README.md`,
`Makefile`, `scripts/`, and generated build output out of `$HOME` when running
`stow -S --no-folding xray-config`.

The source of truth is now Jsonnet. Pick a profile and render JSON:

First create the local secrets you need:

```sh
mkdir -p .config/xray/secrets
cp .config/xray/secrets.example/vless-reality.libsonnet .config/xray/secrets/vless-reality.libsonnet
cp .config/xray/secrets.example/vmess.libsonnet .config/xray/secrets/vmess.libsonnet
cp .config/xray/secrets.example/http.libsonnet .config/xray/secrets/http.libsonnet
cp .config/xray/secrets.example/private-dns.libsonnet .config/xray/secrets/private-dns.libsonnet
cp .config/xray/secrets.example/routing.libsonnet .config/xray/secrets/routing.libsonnet
cp .config/xray/secrets.example/dns-hosts.libsonnet .config/xray/secrets/dns-hosts.libsonnet
```

Then edit the copied files with real outbound values. The `.config/xray/secrets/` directory is ignored by git. You only need the file used by the profile you render: vless profiles use `vless-reality`, vmess profiles use `vmess`, and forwarding profiles use `http`.

```sh
scripts/gen-config vlr_sp1_rp_tp0
scripts/gen-config vlr_sp1_rp_tp0 ~/.config/xray/config.json
```

Run xray directly from Jsonnet output:

```sh
scripts/run-profile vlr_sp1_rp_tp0
```

Or choose dimensions and run xray through the wrapper:

```sh
.local/bin/xray_wrapper --outbound vless-reality --dns split-private-on --routing proxy --tproxy off
.local/bin/xray_wrapper --outbound http --dns forward-hijack --routing forward --tproxy on
```

Use `--print-profile` to inspect the resolved profile name, or `--dry-run` to render JSON without starting xray.

After installing with stow, the wrapper is available as `xray_wrapper` from `~/.local/bin` and reads config from `${XDG_CONFIG_HOME:-$HOME/.config}/xray`. Set `XRAY_CONFIG_HOME` to override that path.
For non-interactive environments such as systemd, you can also set `JSONNET_BIN`
and `XRAY_BIN` so the wrapper does not depend on systemd's minimal `PATH`.

Systemd example:

```sh
sudo install -m 0644 systemd/xray-wrapper.service /etc/systemd/system/xray-wrapper.service
sudo systemctl edit --full xray-wrapper.service
sudo systemctl daemon-reload
sudo systemctl enable --now xray-wrapper.service
```

Before enabling it, fill the placeholders in the installed unit:

- `ExecStart=/usr/bin/env xray_wrapper --profile PROFILE_NAME`: choose the profile to run; set `PATH` or replace `xray_wrapper` with its absolute path
- `XRAY_CONFIG_HOME=/home/USER/.config/xray`: point to the installed XDG config
- `JSONNET_BIN=/usr/bin/jsonnet` and `XRAY_BIN=/usr/bin/xray`: point to the real executables if systemd's `PATH` is not enough
- `PATH=...`: include `~/.local/bin` if you use `xray_wrapper` without an absolute path

The unit is intended as a system service because tproxy profiles normally need
root privileges. It is excluded from stow by `.stow-local-ignore`, so installing
the dotfiles will not link it into `$HOME`.

Build every known profile into `.config/xray/build/config-*.json`:

```sh
make all
```

The `.config/xray/build/` directory is also ignored by git because generated config files include secrets.

Profiles are generated from the full Cartesian product of the dimensions below. List them with:

```sh
jsonnet -S .config/xray/jsonnet/profile-names.jsonnet
```

Profile-specific choices live in `.config/xray/jsonnet/profiles.libsonnet`. A profile is assembled from these dimensions:

- outbound: `vlessReality(...)`, `vmess(...)`, or `forwardHttp(...)`
- DNS policy:
  - `system`: no Xray DNS object; DNS is left to the client/system
  - `forward-hijack`: captured DNS goes to Xray DNS, and upstream DNS queries are routed through the primary outbound
  - `split-hijack`: captured DNS goes to Xray DNS, and upstream DNS queries are split between direct/proxy DNS branches
- routing: `forward` or `proxy`
- transparent proxy: `tproxy=true` adds the tproxy inbound, tproxy routing rules, and `sockopt.mark`; `forward-hijack` and `split-hijack` add `to-dns`

Profile names use short tokens:

| Dimension | Long value | Token |
| --- | --- | --- |
| outbound | `http` | `http` |
| outbound | `vless-reality` | `vlr` |
| outbound | `vmess` | `vm` |
| DNS policy | `system` | `sys` |
| DNS policy | `forward-hijack` | `fwd` |
| DNS policy | `split-private-off` | `sp0` |
| DNS policy | `split-private-on` | `sp1` |
| routing | `forward` | `rf` |
| routing | `proxy` | `rp` |
| tproxy | `off` | `tp0` |
| tproxy | `on` | `tp1` |

Format:

```text
<outbound>_<dns>_<routing>_<tproxy>
```

Examples:

```text
vlr_sp1_rp_tp0
http_fwd_rf_tp1
vm_sys_rp_tp1
```

Library layout:

- `.config/xray/jsonnet/lib/xray.libsonnet`: aggregate import
- `.config/xray/jsonnet/lib/common.libsonnet`: log and shared sniffing settings
- `.config/xray/jsonnet/lib/inbounds.libsonnet`: HTTP proxy inbound and tproxy inbound
- `.config/xray/jsonnet/lib/outbounds.libsonnet`: vless reality, vmess, HTTP forward, direct, block, and tproxy DNS outbounds
- `.config/xray/jsonnet/lib/dns.libsonnet`: DNS object builders
- `.config/xray/jsonnet/lib/dns-policies.libsonnet`: DNS policy patches, including DNS object, DNS outbound, and DNS routing rules
- `.config/xray/jsonnet/lib/routing.libsonnet`: routing mode templates
- `.config/xray/jsonnet/lib/config.libsonnet`: final assembly from outbound, DNS policy, routing mode, and tproxy
