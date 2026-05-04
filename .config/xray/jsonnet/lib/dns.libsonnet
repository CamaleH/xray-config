local dnsHosts = import '../../secrets/dns-hosts.libsonnet';
local hosts = dnsHosts.hosts;

local ecsServers(clientIp) = if clientIp == null then [] else [
  {
    address: '8.8.8.8',
    clientIp: clientIp,
    skipFallback: true,
    domains: ['geosite:geolocation-!cn'],
  },
  {
    address: '8.8.4.4',
    clientIp: clientIp,
    skipFallback: true,
    domains: ['geosite:geolocation-!cn'],
    finalQuery: true,
  },
  // branch 4 for 未知域名
  // 未知域名，中国优先，若非预期结果则尝试优化代理
  {
    address: '8.8.8.8',
    clientIp: clientIp,
    expectIPs: ['geoip:cn'],
  },
  {
    address: '8.8.4.4',
    clientIp: clientIp,
    expectIPs: ['geoip:cn'],
  },
];

{
  hosts:: hosts,

  // DNS policy for forward-all profiles. DNS queries should enter routing as
  // dns-proxy and then use the primary outbound, not freedom/direct.
  forwardHijack():: {
    hosts: hosts,
    servers: [
      {
        address: 'https://1.1.1.1/dns-query',
        skipFallback: true,
      },
      {
        address: 'https://8.8.8.8/dns-query',
        skipFallback: true,
      },
    ],
    tag: 'dns-proxy',
    enableParallelQuery: true,
  },

  // privateDnsServers are prepended for domains that should be resolved by
  // private-network DNS and return private addresses.
  splitHijack(privateDnsServers=[], clientIp=null):: {
    hosts: hosts,
    servers:
      privateDnsServers
      + [
        // branch 1.1 for google
        // 使用domains匹配，google相关的网站直接使用 1.1.1.1 和 8.8.8.8
        // 防止谷歌人机验证卡住、防止谷歌中国被监控（因为大量三方网站可能加载谷歌字体之类的）
        {
          address: '1.1.1.1',
          skipFallback: true,
          domains: ['geosite:google', 'geosite:google-cn'],
        },
        {
          address: '8.8.8.8',
          skipFallback: true,
          domains: ['geosite:google', 'geosite:google-cn'],
          finalQuery: true,
        },
        // branch 1.2 for apple
        // 使用国内dns解析apple域名，实际上后面的疑似国外域名的查询链也会命中
        // 所以如果国内dns查到了国内ip，就会用国内的ip
        // 否则会接上branch 3，因为最后没一finalQuery
        {
          "tag": "dns-direct",
          "address": "223.5.5.5",
          "skipFallback": true,
          "domains": ["geosite:apple", "geosite:apple-cn"],
          "expectIPs": ["geoip:cn"]
        },
        {
          "tag": "dns-direct",
          "address": "114.114.114.114",
          "skipFallback": true,
          "domains": ["geosite:apple", "geosite:apple-cn"],
          "expectIPs": ["geoip:cn"]
        },
        // branch 2 for 疑似国内的域名
        // 通过直连解析社区认为在中国有节点的域，若非预期结果可能是被墙或退出中国
        // 通过代理解析社区认为在中国有节点的域，供被墙或退出中国时回落
        {
          tag: 'dns-direct',
          address: '223.5.5.5',
          skipFallback: true,
          domains: ['geosite:cn'],
          expectIPs: ['geoip:cn'],
        },
        {
          tag: 'dns-direct',
          address: '114.114.114.114',
          skipFallback: true,
          domains: ['geosite:cn'],
          expectIPs: ['geoip:cn'],
        },
        {
          address: '1.1.1.1',
          skipFallback: true,
          domains: ['geosite:cn'],
        },
        {
          address: '8.8.8.8',
          skipFallback: true,
          domains: ['geosite:cn'],
          finalQuery: true,
        },
        // branch 3 for 疑似国外的域名
        // 通过代理解析社区认为非中国本土的域，若非预期结果则尝试优化直连
        // 也就是下面的ecsServers(clientIp)
        {
          address: '1.1.1.1',
          skipFallback: true,
          domains: ['geosite:geolocation-!cn'],
          expectIPs: ['geoip:!cn'],
        },
        {
          address: '8.8.8.8',
          skipFallback: true,
          domains: ['geosite:geolocation-!cn'],
          expectIPs: ['geoip:!cn'],
        },
      ]
      // branch 4 在ecsServers那边
      + ecsServers(clientIp)
      + [
        '1.1.1.1',
        '8.8.8.8',
      ],
    tag: 'dns-proxy',
    enableParallelQuery: true,
  },

  default:: self.splitHijack,
}
