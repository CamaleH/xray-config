local common = import 'common.libsonnet';
local inbounds = import 'inbounds.libsonnet';
local outbounds = import 'outbounds.libsonnet';
local dns = import 'dns.libsonnet';
local dnsPolicies = import 'dns-policies.libsonnet';
local routing = import 'routing.libsonnet';
local config = import 'config.libsonnet';

// Public facade for profile files.
common + {
  inbounds:: inbounds,
  outbounds:: outbounds,
  dnsLib:: dns,
  dnsPolicies:: dnsPolicies,
  routingLib:: routing,
  config:: config,

  vlessReality:: outbounds.vlessReality,
  vmess:: outbounds.vmess,
  forwardHttp:: outbounds.forwardHttp,
}
