proxies:
  - name: Reality-Vision
    type: vless
    server: "__ENDPOINT__"
    port: __PORT__
    uuid: "__UUID__"
    network: tcp
    tls: true
    udp: true
    flow: xtls-rprx-vision
    packet-encoding: xudp
    servername: "__SERVER_NAME__"
    reality-opts:
      public-key: "__PUBLIC_KEY__"
      short-id: "__SHORT_ID__"
    client-fingerprint: chrome
    encryption: ""
    smux:
      enabled: false
