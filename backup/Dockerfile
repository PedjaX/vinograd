# Rezervna kopija: noćni pg_dump baze + slanje na Google Drive (rclone).
# Ista glavna verzija PostgreSQL-a kao servis db, da pg_dump/psql odgovaraju bazi.
FROM postgres:16-alpine
RUN apk add --no-cache rclone curl jq tzdata
COPY kopija povezi-drive vrati-kopiju raspored /usr/local/bin/
RUN chmod +x /usr/local/bin/kopija /usr/local/bin/povezi-drive /usr/local/bin/vrati-kopiju /usr/local/bin/raspored
ENTRYPOINT []
CMD ["raspored"]
