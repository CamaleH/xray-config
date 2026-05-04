local common = import 'common.libsonnet';
local inbounds = import 'inbounds.libsonnet';
local outbounds = import 'outbounds.libsonnet';
local dnsPolicies = import 'dns-policies.libsonnet';
local routing = import 'routing.libsonnet';

{
  routingConfig(mode, tproxy=false, extraRules=[], directDomains=[]):: (
    if mode == 'forward' then routing.forward(tproxy=tproxy, extraRules=extraRules)
    else if mode == 'proxy' then routing.proxy(tproxy=tproxy, extraRules=extraRules, directDomains=directDomains)
    else error 'unknown routing mode: ' + mode
  ),

  // Assemble config from orthogonal dimensions:
  // outbound: vless-reality, vmess, or http
  // dnsPolicy: system, forward-hijack, or split-hijack
  // routingMode: forward or proxy
  // tproxy: false for explicit proxy, true for transparent proxy
  buildConfig(proxyOutbound, dnsPolicy='split-hijack', privateDnsServers=[], privateDnsClientIp=null, routingMode='proxy', tproxy=false, directDomains=[]):: (
    local dnsPatch =
      if dnsPolicy == 'split-hijack' then dnsPolicies.splitHijack(privateDnsServers=privateDnsServers, clientIp=privateDnsClientIp)
      else dnsPolicies.byName(dnsPolicy);
    {
      log: common.log,
      inbounds: [inbounds.httpProxy()] + (if tproxy then [inbounds.tproxy()] else []),
      outbounds:
        [
          // Transparent proxy needs SO_MARK on all egress sockets to avoid
          // routing xray's own connections back into tproxy.
          if tproxy then outbounds.withTproxyMark(proxyOutbound) else proxyOutbound,
          outbounds.direct(tproxy),
          outbounds.block(),
        ]
        + dnsPatch.outboundsExtra(tproxy=tproxy),
      routing: $.routingConfig(
        mode=routingMode,
        tproxy=tproxy,
        extraRules=dnsPatch.routingRules(tproxy=tproxy),
        directDomains=directDomains
      ),
    } + if dnsPatch.dns != null then { dns: dnsPatch.dns } else {}
  ),

}
