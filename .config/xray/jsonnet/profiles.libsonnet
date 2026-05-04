local x = import 'lib/xray.libsonnet';

// Secrets are split by outbound protocol so a profile only needs the secret it
// actually uses.
local vlessReality = import '../secrets/vless-reality.libsonnet';
local vmessSecret = import '../secrets/vmess.libsonnet';
local http = import '../secrets/http.libsonnet';
local privateDns = import '../secrets/private-dns.libsonnet';
local routingSecrets = import '../secrets/routing.libsonnet';

local outbounds = {
  http: {
    name: 'http',
    outbound: x.forwardHttp(http.address, http.port),
  },

  vlr: {
    name: 'vlr',
    outbound: x.vlessReality(
      address=vlessReality.address,
      port=vlessReality.port,
      id=vlessReality.id,
      serverName=vlessReality.reality.serverName,
      publicKey=vlessReality.reality.publicKey,
      shortId=vlessReality.reality.shortId
    ),
  },

  vm: {
    name: 'vm',
    outbound: x.vmess(
      address=vmessSecret.address,
      port=vmessSecret.port,
      id=vmessSecret.id
    ),
  },
};

local dnsPolicies = {
  sys: {
    name: 'sys',
    policy: 'system',
    privateDnsServers: [],
  },
  fwd: {
    name: 'fwd',
    policy: 'forward-hijack',
    privateDnsServers: [],
  },
  sp0: {
    name: 'sp0',
    policy: 'split-hijack',
    privateDnsServers: [],
  },
  sp1: {
    name: 'sp1',
    policy: 'split-hijack',
    privateDnsServers: privateDns.servers,
  },
};

local routingModes = {
  forward: 'rf',
  proxy: 'rp',
};

local tproxyModes = {
  tp0: false,
  tp1: true,
};

local profileName(outboundName, dnsName, routingName, tproxyName) =
  outboundName + '_' + dnsName + '_' + routingName + '_' + tproxyName;

{
  [profileName(outboundSpec.name, dnsSpec.name, routingModes[routingMode], tproxyName)]:
    x.config.buildConfig(
      proxyOutbound=outboundSpec.outbound,
      dnsPolicy=dnsSpec.policy,
      privateDnsServers=dnsSpec.privateDnsServers,
      privateDnsClientIp=if std.objectHas(privateDns, 'clientIp') then privateDns.clientIp else null,
      routingMode=routingMode,
      tproxy=tproxyModes[tproxyName],
      directDomains=routingSecrets.directDomains
    )
  for outboundSpec in std.objectValues(outbounds)
  for dnsSpec in std.objectValues(dnsPolicies)
  for routingMode in std.objectFields(routingModes)
  for tproxyName in std.objectFields(tproxyModes)
}
