# solr-docker
Docker image creation for Apache Solr including libraries as needed for the Goobi Viewer

## Usage
In order to use this image, Zookeeper is required and needs to be configured via environment variables:
```yml
services:
  solr:
    image: ghcr.io/intranda/goobi-viewer-docker-solr
    depends_on:
      - zookeeper
    restart: unless-stopped
    environment:
      ZK_HOST: zookeeper:2181 # This setting must match the zookeeper service name
      TZ: Europe/Berlin
      # for further configuration check documentation of official Solr docker image
    volumes:
      - type: volume
        source: persistent-solr-data-volume
        target: /var/solr
    ports:
      - 8983:8983

  zookeeper:
    image: zookeeper:3.9.3
    restart: unless-stopped
    environment:
      TZ: Europe/Berlin
    volumes:
      - type: volume
        source: persistent-zookeeper-data-volume
        target: /data

volumes:
  persistent-solr-data-volume:
  persistent-zookeeper-data-volume:
```

## Standalone mode (development and tests)
Without `ZK_HOST` the image starts a plain Solr without ZooKeeper and creates a single core `current` with the Goobi viewer configset:
```yml
services:
  solr:
    image: ghcr.io/intranda/goobi-viewer-docker-solr
    ports:
      - 127.0.0.1:8983:8983
```
The core is then available at `http://localhost:8983/solr/current`. This mode is meant for development and automated tests; use SolrCloud with ZooKeeper (above) for production.

`test/run-tests.sh` builds the image and checks both modes.

## Schema update instructions
- Make changes to the `config/schema.xml` as required.

## Solr update instructions
- Change version of Solr image in first line of `Dockerfile`.
- Adapt Patches in `patches/` directory, if necessary.
- For changes in `solr.in.sh.patch`, adapt the `Dockerfile` environment variables accordingly.
