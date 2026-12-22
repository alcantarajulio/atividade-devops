FROM python:3.12-slim

ENV PYTHONDONTWRITEBYTECODE=1

WORKDIR /app

RUN useradd --create-home --uid 10001 loja

COPY loja ./loja
COPY dados ./dados

USER loja

CMD ["python", "-m", "loja"]
