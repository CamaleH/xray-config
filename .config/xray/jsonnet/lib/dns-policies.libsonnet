local dns = import 'dns.libsonnet';
local outbounds = import 'outbounds.libsonnet';

{
  system:: {
    dns: null,
    outboundsExtra(tproxy=false):: [],
    routingRules(tproxy=false):: [],
  },

  forwardHijack:: {
    dns: dns.forwardHijack(),
    outboundsExtra(tproxy=false):: if tproxy then outbounds.tproxyExtras() else [],
    routingRules(tproxy=false):: [
      {
        inboundTag: ['dns-proxy'],
        outboundTag: 'proxy',
      },
    ] + if tproxy then [
      {
        inboundTag: ['tproxy-in'],
        port: 53,
        network: 'udp',
        outboundTag: 'to-dns',
      },
    ] else [],
  },

  splitHijack(privateDnsServers=[], clientIp=null):: {
    dns: dns.splitHijack(privateDnsServers=privateDnsServers, clientIp=clientIp),
    outboundsExtra(tproxy=false):: if tproxy then outbounds.tproxyExtras() else [],
    routingRules(tproxy=false):: [
      {
        inboundTag: ['dns-direct'],
        outboundTag: 'direct',
      },
      {
        inboundTag: ['dns-proxy'],
        outboundTag: 'proxy',
      },
    ] + if tproxy then [
      {
        inboundTag: ['tproxy-in'],
        port: 53,
        network: 'udp',
        outboundTag: 'to-dns',
      },
    ] else [],
  },

  byName(policy):: (
    if policy == 'system' then self.system
    else if policy == 'forward-hijack' then self.forwardHijack
    else if policy == 'split-hijack' then self.splitHijack()
    else error 'unknown dns policy: ' + policy
  ),
}
