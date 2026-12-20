# RustDesk Web Client — implantação própria

Este pacote prepara um cliente RustDesk no navegador em `https://TEU-DOMINIO/web/`, com HTTPS/WSS automático e um servidor RustDesk Server OSS (`hbbs` + `hbbr`).

**Nota importante sobre o código:** a interface Flutter Web do RustDesk está no repositório oficial. O núcleo JavaScript de protocolo necessário ao navegador não está publicado nesse repositório. O Dockerfile usa uma implementação comunitária compatível, fixada no commit `18e048b783bc4d7fc4b3ec69c794c27d30f050f1`, que monta o núcleo no shell Web do RustDesk. Não é uma distribuição oficial da equipa RustDesk. O projeto comunitário mantém os seus avisos e licenças AGPL no próprio build.

## Requisitos

- Uma VPS Linux com Docker Engine e Docker Compose v2.
- Um domínio/subdomínio público, por exemplo `remote.exemplo.pt`, com DNS A (e AAAA, se utilizares IPv6) apontado para o IP da VPS.
- Portas 80 e 443 acessíveis pela Internet para o Caddy obter e renovar o certificado TLS.
- Portas TCP 21115, 21116 e 21117 e UDP 21116 acessíveis para o serviço RustDesk.

Este stack não é adequado a alojamento estático isolado: o servidor RustDesk precisa de portas de rede próprias. Um serviço que só aceite HTTP não substitui a VPS.

## Instalar

1. Clona o teu repositório e entra nesta pasta:

   ```bash
   git clone -b web-client-deploy https://github.com/tomasffmorais-pixel/rustdesk.git
   cd rustdesk/web-client/deploy
   ```

2. Cria o ficheiro de configuração:

   ```bash
   cp .env.example .env
   ```

3. Edita `.env`. Substitui `remote.example.com` pelo teu domínio real em `DOMAIN` e `RD_ID_SERVER`. Para RustDesk Server OSS, deixa `RD_API_SERVER` vazio.

4. Inicia os serviços:

   ```bash
   docker compose --env-file .env -f compose.yml up -d --build
   ```

   A primeira construção descarrega o Flutter SDK e compila o cliente Web, pelo que pode demorar e consumir vários GB de espaço temporário.

5. Abre:

   ```
   https://TEU-DOMINIO/web/
   ```

O servidor cria a chave pública em `data/id_ed25519.pub`. O container Web lê essa chave e injeta-a em `rd-config.js`; o browser recebe o endereço WSS e a chave pública como configuração inicial.

## Configurar os computadores a controlar

Instala o cliente RustDesk normal em cada computador que pretendes aceder. Nas definições de rede desse cliente, configura o mesmo servidor de ID/domínio e a chave pública encontrada em `data/id_ed25519.pub`. O acesso tem de ser autorizado no computador remoto e protegido com as opções de segurança do RustDesk.

O cliente Web é o controlador no browser. Não transforma uma aba do browser num anfitrião remoto sem supervisão.

## Portas e segurança

- Publica TCP 80/443 para o Caddy.
- Publica TCP 21115, TCP/UDP 21116 e TCP 21117 para o servidor RustDesk.
- **Não publiques TCP 21118 nem 21119 no host.** São os WebSockets internos de `hbbs` e `hbbr`; só o Caddy deve alcançá-los na rede Docker.
- O proxy define `X-Real-IP` e encaminha os WebSockets. Os serviços RustDesk confiam nesses cabeçalhos, por isso não exponhas diretamente as portas 21118/21119.
- Não publiques a pasta `data/`, o ficheiro `.env` ou a chave privada `id_ed25519`. Mantém backups seguros da pasta `data/`.
- O valor de `id_ed25519.pub` é uma chave pública; a chave privada nunca deve ser copiada para o site ou partilhada.

## Operação

Ver logs:

```bash
docker compose --env-file .env -f compose.yml logs -f web hbbs hbbr
```

Parar sem apagar chaves:

```bash
docker compose --env-file .env -f compose.yml down
```

Não uses `down -v` nem apagues `data/` se quiseres preservar a identidade do servidor.

## Limites conhecidos

A implementação Web é comunitária e não garante paridade total com o cliente desktop. O projeto de origem documenta limitações como encaminhamento de portas e retoma de transferências. Testa teclado, área de transferência, ficheiros e codecs nos browsers que vais utilizar antes de depender dele em produção.


## Publicar apenas a interface Web

Também é possível publicar a interface num alojamento estático (por exemplo, Render Static Site) com o comando `bash web-client/build-static.sh` e pasta de publicação `public`. Isso disponibiliza o cliente no browser, mas não cria `hbbs`/`hbbr`, nem fornece WebSocket de rendezvous/relay: para sessões reais, aponta o cliente para um servidor RustDesk compatível com WebSocket seguro. O stack Docker Compose acima inclui essa infraestrutura, mas requer uma VPS com as portas indicadas.
