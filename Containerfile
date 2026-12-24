FROM python:3.12-slim@sha256:229a2c5bfa27522db7815ea81f9bed70af17ccb9de9fc7ad142b1877b5830d36 AS patched-base
# Debian's fix for CVE-2026-13221, CVE-2026-42496 and CVE-2026-8376.
RUN apt-get update \
    && apt-get install -y --no-install-recommends --only-upgrade perl-base=5.40.1-6+deb13u1 \
    && rm -rf /var/lib/apt/lists/*

FROM patched-base AS build

ARG CFO_SOURCE_REVISION
WORKDIR /build
COPY . .
RUN python scripts/build_source_manifest.py --root . --revision "${CFO_SOURCE_REVISION}" \
    && python -m pip wheel --no-cache-dir --no-deps --wheel-dir /wheels .

FROM patched-base

WORKDIR /app
COPY --from=build /wheels /wheels
RUN python -m pip install --no-cache-dir /wheels/*.whl && rm -rf /wheels \
    && mkdir -p /data && chown 65532:65532 /data
COPY --from=build --chown=65532:65532 /build/.cfo-source.json /app/.cfo-source.json
COPY --from=build --chown=65532:65532 /build/counterfactual_ops /app/counterfactual_ops
COPY --from=build --chown=65532:65532 /build/examples /app/examples
COPY --from=build --chown=65532:65532 /build/evidence /app/evidence
USER 65532:65532
ENV PYTHONUNBUFFERED=1
EXPOSE 8080
VOLUME ["/data"]
CMD ["python", "-m", "counterfactual_ops.hosted"]
