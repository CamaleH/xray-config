{
  // Optional private-network DNS branches. Keep the real file in
  // secrets/private-dns.libsonnet.
  //
  // Use this when private domains should be resolved by private DNS servers
  // and should return private IP addresses.
  servers: [
    {
      tag: 'dns-direct',
      address: 'your-private-dns-address-1',
      skipFallback: true,
      domains: ['domain:internal.example'],
      expectIPs: ['geoip:private'],
    },
    {
      tag: 'dns-direct',
      address: 'your-private-dns-address-2',
      skipFallback: true,
      domains: ['domain:internal.example'],
      expectIPs: ['geoip:private'],
      finalQuery: true,
    },
  ],

  // Optional ECS client IP used by public DNS queries for CDN optimization.
  // Leave it null when there is no stable/private value to share.
  clientIp: null,
}
