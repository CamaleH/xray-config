{
  tproxyBaseRules():: [
    // Let NTP bypass the proxy.
    {
      inboundTag: ['tproxy-in'],
      port: 123,
      network: 'udp',
      outboundTag: 'direct',
    },
  ],

  // Forward routing is for HTTP-forward style profiles: most traffic goes to
  // the first outbound, with only local/special destinations bypassing it.
  forward(tproxy=false, extraRules=[]):: {
    domainStrategy: 'IPOnDemand',
    rules:
      (if tproxy then $.tproxyBaseRules() else [])
      + extraRules
      + [
        {
          type: 'field',
          outboundTag: 'direct',
          ip: ['geoip:private'],
        },
      ],
  },

  // Domain rules are used for special cases, while the main domestic/foreign
  // split is IP based after DNS resolution.
  proxy(tproxy=false, extraRules=[], directDomains=[]):: {
    domainStrategy: 'IPOnDemand',
    rules:
      (if tproxy then $.tproxyBaseRules() else [])
      + extraRules
      + [
        {
          protocol: ['bittorrent'],
          outboundTag: 'direct',
        },
        {
          domain: ['geosite:category-ads-all'],
          outboundTag: 'block',
        },
      ]
      + (if std.length(directDomains) > 0 then [
        {
          domain: directDomains,
          outboundTag: 'direct',
        },
      ] else [])
      + [
        {
          ip: ['geoip:cn', 'geoip:private'],
          outboundTag: 'direct',
        },
      ],
  },

  default:: $.proxy,
}
