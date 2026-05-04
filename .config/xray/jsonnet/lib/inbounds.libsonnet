local common = import 'common.libsonnet';

{
  // Normal explicit proxy entry point for browsers, shells, or system proxy.
  httpProxy(tag='proxy-in', listen=null, port=10800):: {
    tag: tag,
    port: port,
    protocol: 'http',
    sniffing: common.sniffing(false),
    settings: {
      auth: 'noauth',
    },
  } + if listen == null then {} else { listen: listen },

  http:: self.httpProxy,

  // Transparent proxy entry point. Kernel routing rules send intercepted
  // traffic here; xray then routes it using the same outbound policy.
  tproxy(port=12345):: {
    tag: 'tproxy-in',
    port: port,
    protocol: 'dokodemo-door',
    settings: {
      network: 'tcp,udp',
      followRedirect: true,
    },
    sniffing: common.sniffing(false),
    streamSettings: {
      sockopt: {
        tproxy: 'tproxy',
      },
    },
  },
}
