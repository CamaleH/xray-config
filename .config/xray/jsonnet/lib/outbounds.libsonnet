{
  // Marked sockets are used only by transparent proxy profiles. The mark lets
  // routing rules exclude xray's own outbound connections from interception.
  tproxySockopt:: {
    sockopt: {
      mark: 2,
    },
  },

  withTproxyMark(outbound):: outbound {
    streamSettings+: $.tproxySockopt,
  },

  vlessReality(address, id, serverName, publicKey, shortId, port=443):: {
    protocol: 'vless',
    settings: {
      vnext: [
        {
          address: address,
          port: port,
          users: [
            {
              id: id,
              encryption: 'none',
              flow: 'xtls-rprx-vision',
            },
          ],
        },
      ],
    },
    streamSettings: {
      network: 'tcp',
      security: 'reality',
      realitySettings: {
        fingerprint: 'chrome',
        serverName: serverName,
        publicKey: publicKey,
        shortId: shortId,
      },
    },
    tag: 'proxy',
  },

  vmess(address, id, port=33443):: {
    protocol: 'vmess',
    settings: {
      vnext: [
        {
          address: address,
          port: port,
          users: [
            {
              id: id,
              level: 0,
            },
          ],
        },
      ],
    },
    streamSettings: {
      network: 'tcp',
      security: 'none',
    },
    tag: 'proxy',
  },

  // Forward to another host's HTTP proxy instead of dialing a VPS directly.
  forwardHttp(address, port=10800):: {
    protocol: 'http',
    settings: {
      servers: [
        {
          address: address,
          port: port,
        },
      ],
    },
    streamSettings: {
      security: 'none',
      tlsSettings: {
        allowInsecure: false,
      },
    },
  },

  // Direct outbound receives the same tproxy mark when transparent proxy is on.
  direct(mark=true):: ({
    protocol: 'freedom',
    settings: {
      domainStrategy: 'UseIPv4',
    },
  } + (if mark then {
    streamSettings: {
      sockopt: $.tproxySockopt.sockopt,
    },
  } else {}) + {
    tag: 'direct',
  }),

  block(tag='block'):: {
    protocol: 'blackhole',
    settings: {},
  } + if tag == null then {} else { tag: tag },

  // Built-in DNS outbound is needed when tproxy captures UDP/53.
  dns(mark=true):: {
    tag: 'to-dns',
    protocol: 'dns',
    streamSettings: if mark then {
      sockopt: $.tproxySockopt.sockopt,
    } else {},
  },

  tproxyExtras():: [
    self.dns(true),
  ],
}
