"""Mede a velocidade da API publicada, com poucos pedidos espaçados. Não é teste de carga.

São 50 pedidos por rota, um de cada vez, com meio segundo entre eles: um uso normal, dentro do plano gratuito.
Com o e-mail e a senha da conta, mede também o perfil, que passa pelo login e pelo banco. Só faz leituras.

Uso, dentro da pasta api: .venv\\Scripts\\python.exe -m scripts.measure_latency
"""

import getpass
import http.client
import json
import statistics
import sys
import time
from pathlib import Path
from urllib.parse import urlsplit

MOBILE = Path(__file__).resolve().parents[2] / "mobile"
REQUESTS = 50
PAUSE_SECONDS = 0.5
TIMEOUT_SECONDS = 120  # a API gratuita pode levar mais de um minuto para acordar


def app_settings() -> dict[str, str]:
    """Endereços públicos que o próprio app usa."""
    values = {}
    for name in (".env", ".env.production"):
        path = MOBILE / name
        lines = path.read_text(encoding="utf-8").splitlines() if path.exists() else []
        values.update(line.split("=", 1) for line in lines if "=" in line and not line.startswith("#"))
    return {key: value.strip() for key, value in values.items()}


class Client:
    """Mantém a conexão aberta entre os pedidos, como o navegador faz."""

    def __init__(self, url: str):
        address = urlsplit(url)
        kind = http.client.HTTPSConnection if address.scheme == "https" else http.client.HTTPConnection
        self.connection = kind(address.hostname, address.port, timeout=TIMEOUT_SECONDS)

    def send(
        self, method: str, path: str, body: dict | None = None, **headers: str
    ) -> tuple[int, bytes, float]:
        data = None if body is None else json.dumps(body)
        start = time.perf_counter()
        try:
            self.connection.request(method, path, data, {"Content-Type": "application/json", **headers})
            response = self.connection.getresponse()
            content = response.read()
        except (OSError, http.client.HTTPException):
            self.connection.close()  # o próximo pedido abre outra
            return 0, b"", (time.perf_counter() - start) * 1000
        return response.status, content, (time.perf_counter() - start) * 1000


def sign_in(url: str, key: str) -> str | None:
    email = input("E-mail da conta do SIGO (Enter para medir só a rota aberta): ").strip()
    if not email:
        return None
    password = getpass.getpass("Senha da conta do SIGO (não aparece ao digitar): ")
    status, content, _ = Client(url).send(
        "POST", "/auth/v1/token?grant_type=password", {"email": email, "password": password}, apikey=key
    )
    if status != 200:
        sys.exit(f"Não foi possível entrar (código {status}). Confira o e-mail e a senha.")
    return json.loads(content)["access_token"]


def measure(client: Client, path: str, **headers: str) -> None:
    times, failures = [], []
    for _ in range(REQUESTS):
        status, _, elapsed = client.send("GET", path, **headers)
        if status == 200:
            times.append(elapsed)
        else:
            failures.append(status)
        time.sleep(PAUSE_SECONDS)
    if len(times) < 2:
        print(f"{path:<14} sem respostas suficientes. Códigos: {sorted(set(failures))}")
        return
    cuts = statistics.quantiles(times, n=100, method="inclusive")
    print(
        f"{path:<14} média {statistics.fmean(times):.0f} | p50 {cuts[49]:.0f} | p95 {cuts[94]:.0f} | "
        f"p99 {cuts[98]:.0f} | pior {max(times):.0f} ms | "
        f"{len(times)} certas, {len(failures)} falhas"
    )


def main() -> None:
    settings = app_settings()
    api = settings["EXPO_PUBLIC_API_URL"]
    token = sign_in(settings["EXPO_PUBLIC_SUPABASE_URL"], settings["EXPO_PUBLIC_SUPABASE_PUBLISHABLE_KEY"])

    client = Client(api)
    status, _, elapsed = client.send("GET", "/health")
    if status != 200:
        sys.exit(f"A API não respondeu (código {status}).")
    print(f"{time.strftime('%d/%m/%Y %H:%M')}  {api}")
    print(f"Primeiro pedido, que abre a conexão e acorda a API se preciso: {elapsed:.0f} ms")
    measure(client, "/health")
    if token:
        measure(client, "/v1/profile", Authorization=f"Bearer {token}")


if __name__ == "__main__":
    main()
