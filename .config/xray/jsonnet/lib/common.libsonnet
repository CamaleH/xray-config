{
  log:: {
    loglevel: 'warning',
  },

  sniffing(routeOnly=false):: {
    enabled: true,
    destOverride: ['http', 'tls', 'quic'],
    routeOnly: routeOnly,
  },
}
