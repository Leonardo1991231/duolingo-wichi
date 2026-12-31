"""Panel editorial local de Wichí Fácil. Ejecutar desde cualquier carpeta."""
import base64
import hashlib
import json
import mimetypes
from http.server import BaseHTTPRequestHandler, HTTPServer
from pathlib import Path
import subprocess
from urllib.parse import unquote, urlparse
import webbrowser

ROOT = Path(__file__).resolve().parents[2]
HERE = Path(__file__).resolve().parent
CATALOG = ROOT / "assets/editorial/catalogo.json"
MEDIA = CATALOG.parent / "media"
LOCAL = HERE / ".local"
DRAFT = LOCAL / "borradores.json"
EXTENSIONS = {
    "imagen": {".jpg", ".jpeg", ".png", ".webp", ".gif"},
    "audio": {".mp3", ".wav", ".m4a", ".ogg", ".aac", ".webm", ".mp4"},
    "video": {".mp4", ".webm", ".mov"},
}
LIMIT = 20 * 1024 * 1024


def read_json(path):
    return json.loads(path.read_text(encoding="utf-8")) if path.exists() else []


def write_json(path, value):
    path.parent.mkdir(parents=True, exist_ok=True)
    temp = path.with_suffix(".tmp")
    temp.write_text(json.dumps(value, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    temp.replace(path)


def git(*args):
    result = subprocess.run(["git", *args], cwd=ROOT, text=True, capture_output=True)
    if result.returncode:
        raise ValueError(result.stderr.strip() or result.stdout.strip() or "Git no pudo completar la operación.")
    return result.stdout.strip()


def prepare_entry(raw):
    entry = {}
    for field, maximum in (("id", 80), ("wichi", 100), ("castellano", 200), ("descripcion", 1000)):
        value = str(raw.get(field, "")).strip()
        if len(value) > maximum or (field != "descripcion" and not value):
            raise ValueError("Completá la palabra y su traducción con textos válidos.")
        entry[field] = value
    for kind, extensions in EXTENSIONS.items():
        item = raw.get(kind) or {}
        if item.get("data"):
            ext = Path(str(item.get("name", ""))).suffix.lower()
            if ext not in extensions:
                raise ValueError("Formato de " + kind + " no admitido.")
            try:
                content = base64.b64decode(item["data"].split(",", 1)[-1], validate=True)
            except ValueError as error:
                raise ValueError("Archivo inválido.") from error
            if not content or len(content) > LIMIT:
                raise ValueError("Cada archivo debe ocupar hasta 20 MB.")
            name = hashlib.sha256(content).hexdigest() + ext
            entry[kind] = {"asset": "assets/editorial/media/" + name}
            entry.setdefault("_files", {})[name] = content
        elif item.get("asset"):
            name = Path(str(item["asset"])).name
            if item["asset"] != "assets/editorial/media/" + name or not (MEDIA / name).is_file():
                raise ValueError("El archivo publicado ya no está disponible.")
            entry[kind] = {"asset": item["asset"]}
        elif item.get("url"):
            url = str(item["url"]).strip()
            parsed = urlparse(url)
            if parsed.scheme != "https" or not parsed.netloc:
                raise ValueError("Usá un enlace HTTPS válido.")
            entry[kind] = {"url": url}
    return entry


def check_workspace():
    if git("branch", "--show-current") != "main":
        raise ValueError("Abrí una copia del repositorio en la rama main para publicar.")
    if git("diff", "--cached", "--name-only"):
        raise ValueError("Hay cambios preparados en Git. Guardalos antes de publicar.")
    if git("status", "--porcelain", "--", "assets/editorial"):
        raise ValueError("Hay cambios locales en el catálogo. Guardalos antes de publicar.")


def send_changes(message):
    if git("diff", "--cached", "--name-only"):
        git("commit", "-m", message)
    return push_changes()


def push_changes():
    try:
        git("push", "origin", "HEAD:main")
    except ValueError as error:
        return {"published": False, "message": "Guardado en Git local. No se pudo enviar a GitHub. Reintentá el envío. " + str(error)}
    return {"published": True, "message": "Enviado a GitHub. La publicación automática está en marcha."}


def publish(raw):
    check_workspace()
    entry = prepare_entry(raw)
    files = entry.pop("_files", {})
    catalog = read_json(CATALOG)
    index = next((i for i, old in enumerate(catalog) if old["id"] == entry["id"]), None)
    if index is None:
        catalog.append(entry)
    else:
        catalog[index] = entry
    MEDIA.mkdir(parents=True, exist_ok=True)
    for name, data in files.items():
        (MEDIA / name).write_bytes(data)
    write_json(CATALOG, catalog)
    git("add", "--", "assets/editorial/catalogo.json", *["assets/editorial/media/" + name for name in files])
    return send_changes("Publicar contenido editorial")


def remove_entry(entry_id):
    check_workspace()
    catalog = read_json(CATALOG)
    remaining = [item for item in catalog if item.get("id") != entry_id]
    if len(remaining) == len(catalog):
        raise ValueError("La entrada ya no está en el catálogo.")
    write_json(CATALOG, remaining)
    git("add", "--", "assets/editorial/catalogo.json")
    return send_changes("Retirar entrada del catálogo editorial")


class Handler(BaseHTTPRequestHandler):
    def send(self, status, data, content_type="application/json; charset=utf-8"):
        if not isinstance(data, bytes):
            data = json.dumps(data, ensure_ascii=False).encode("utf-8")
        self.send_response(status)
        self.send_header("Content-Type", content_type)
        self.send_header("Content-Length", str(len(data)))
        self.end_headers()
        self.wfile.write(data)

    def do_GET(self):
        path = unquote(urlparse(self.path).path)
        if path == "/":
            return self.send(200, (HERE / "index.html").read_bytes(), "text/html; charset=utf-8")
        if path == "/api/catalog":
            return self.send(200, {"published": read_json(CATALOG), "drafts": read_json(DRAFT)})
        if path.startswith("/media/"):
            name = path.removeprefix("/media/")
            if name == Path(name).name and (MEDIA / name).is_file():
                return self.send(200, (MEDIA / name).read_bytes(), mimetypes.guess_type(name)[0] or "application/octet-stream")
        self.send(404, {"message": "No encontrado."})

    def do_POST(self):
        try:
            size = int(self.headers.get("Content-Length", "0"))
            if size <= 0 or size > 85 * 1024 * 1024:
                raise ValueError("El contenido es demasiado grande.")
            data = json.loads(self.rfile.read(size))
            if self.path == "/api/drafts" and isinstance(data, list):
                write_json(DRAFT, data)
                return self.send(200, {"message": "Borradores guardados."})
            if self.path == "/api/remove" and isinstance(data, dict):
                return self.send(200, remove_entry(data.get("id")))
            if self.path == "/api/retry" and data == {}:
                check_workspace()
                return self.send(200, push_changes())
            if self.path == "/api/publish" and isinstance(data, dict):
                return self.send(200, publish(data))
            self.send(404, {"message": "No encontrado."})
        except (ValueError, OSError, TypeError) as error:
            self.send(400, {"message": str(error)})


if __name__ == "__main__":
    server = HTTPServer(("127.0.0.1", 8765), Handler)
    print("Panel editorial abierto en http://127.0.0.1:8765")
    webbrowser.open("http://127.0.0.1:8765")
    try:
        server.serve_forever()
    except KeyboardInterrupt:
        server.server_close()
