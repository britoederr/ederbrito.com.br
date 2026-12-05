FROM flyway/flyway:11.20.0

# The upstream image bundles every JDBC driver. Couchbase shades Netty 4.1.127
# and the image's own netty-handler is 4.2.7. Both are CVE-2026-75595 (CRITICAL).
# This job only migrates PostgreSQL, so the other drivers are removed and
# netty-handler is replaced with the patched 4.2 line.
RUN find /flyway/drivers -type f -name '*.jar' ! -name 'postgresql-*.jar' -delete \
 && rm -f /flyway/lib/netty/netty-handler-4.2.7.Final.jar

ADD https://repo1.maven.org/maven2/io/netty/netty-handler/4.2.21.Final/netty-handler-4.2.21.Final.jar \
  /flyway/lib/netty/netty-handler-4.2.21.Final.jar

COPY sql /flyway/sql
