# Todo lo que se hace con la consola, por su Device Portal. Solo hace falta Python 3.
#
#   consola.py <ip> estado                      qué hay instalado, si está abierto y cuánto sitio queda
#   consola.py <ip> instalar <paquete.msix>     lo instala, o lo actualiza
#   consola.py <ip> volcado --game <carpeta> --update <carpeta> [--dlc <carpeta>]
#                                               sube tu volcado; si se corta, la misma orden sigue por donde iba
#   consola.py <ip> abrir                       abre el juego (en la consola tiene que haber una sesión iniciada)
#   consola.py <ip> cerrar
#   consola.py <ip> captura [foto.png]          lo que se está viendo en la pantalla
#   consola.py <ip> bajar <archivo> [destino]   de la carpeta del juego al PC: smash.log, traza.txt, vulkan.txt...
#   consola.py <ip> poner <archivo> [carpeta]   del PC a la carpeta del juego: entorno.txt, rutas.txt...
#   consola.py <ip> quitar <archivo>            de la carpeta del juego
#
# La primera vez pregunta el usuario y la contraseña del portal y los guarda en %LOCALAPPDATA%\xbox-devportal, fuera de
# este repositorio. La carpeta del juego es LocalState\Smash4: la crea él mismo la primera vez que se abre.
import argparse
import base64
import concurrent.futures as cf
import contextlib
import getpass
import http.client
import json
import os
import re
import ssl
import sys
import threading
import time
import urllib.parse
import uuid

CREDENCIALES = os.path.join(os.environ.get("LOCALAPPDATA", os.path.expanduser("~")), "xbox-devportal", "credenciales.txt")
JUEGO = "\\LocalState\\Smash4"
VCLIBS = os.path.join(os.environ.get("ProgramFiles(x86)", ""), "Microsoft SDKs", "Windows Kits", "10", "ExtensionSDKs",
                      "Microsoft.VCLibs", "14.0", "Appx", "Retail", "x64", "Microsoft.VCLibs.x64.14.00.appx")
MB = 1 << 20
TROZO = 150 * MB        # el portal corta las subidas de unos 256 MB; el juego lee «dt00.000, dt00.001...» como un archivo
EN_VUELO = 480 * MB     # con más a la vez, una Series S contesta 500 y no entra ninguno
TITULOS = {"game": "0005000010144F00", "update": "0005000E10144F00", "dlc": "0005000C10144F00"}

CTX = ssl._create_unverified_context()      # el portal firma su propio certificado
q = lambda s: urllib.parse.quote(s, safe="")
b64 = lambda s: q(base64.b64encode(s.encode()).decode())


def credenciales():
    if not os.path.exists(CREDENCIALES):
        print("El usuario y la contraseña que pusiste en la consola, en «Remote access settings» de Dev Home:")
        usuario, clave = input("  usuario: ").strip(), getpass.getpass("  contraseña (no se ve al escribirla): ")
        os.makedirs(os.path.dirname(CREDENCIALES), exist_ok=True)
        with open(CREDENCIALES, "w", encoding="utf-8") as f:
            f.write(f"{usuario}:{clave}")
        print("  guardados en", CREDENCIALES)
    with open(CREDENCIALES, encoding="utf-8-sig") as f:
        return f.read().strip()


class Portal:
    def __init__(self, ip):
        self.ip, self.cerrojo, self.hilo = ip, threading.Lock(), threading.local()
        self.base = {"Authorization": "Basic " + base64.b64encode(credenciales().encode()).decode()}
        self.cab = dict(self.base)
        self.permiso(None)

    def permiso(self, viejo):
        """El token que pide todo lo que no sea leer. La consola olvida los antiguos: entonces contesta 403 y se pide otro."""
        with self.cerrojo:
            if self.cab.get("X-CSRF-Token") != viejo:
                return                      # ya lo ha renovado otro hilo
            try:
                c = http.client.HTTPSConnection(self.ip, 11443, context=CTX, timeout=15)
                c.request("GET", "/api/os/info", headers=self.base)
                r = c.getresponse()
                r.read()
            except OSError as e:
                sys.exit(f"No contesta nadie en https://{self.ip}:11443 ({e}).\n"
                         "¿Está la consola encendida, en modo desarrollador y con el portal activado en Dev Home?")
            if r.status == 401:
                sys.exit(f"La consola no acepta ese usuario y esa contraseña. Corrígelos en {CREDENCIALES}")
            token = re.search(r"CSRF-Token=([^;,\s]+)", r.getheader("Set-Cookie") or "")
            if not token:
                sys.exit(f"El portal contesta {r.status} y no da permiso para escribir.")
            c.close()
            self.cab = self.base | {"X-CSRF-Token": token.group(1), "Cookie": f"CSRF-Token={token.group(1)}"}

    def pedir(self, metodo, ruta, cuerpo=None, cab=None, espera=60, destino=None):
        """Una petición, con su conexión por hilo. Devuelve el código y lo que contesta (o lo escribe en destino)."""
        hilo, renovado, intento = self.hilo, 0, 0
        while True:
            mia = self.cab
            try:
                if getattr(hilo, "c", None) is None:
                    hilo.c = http.client.HTTPSConnection(self.ip, 11443, context=CTX, timeout=espera)
                hilo.c.timeout = espera
                if hilo.c.sock:
                    hilo.c.sock.settimeout(espera)
                hilo.c.request(metodo, ruta, body=cuerpo() if cuerpo else None, headers=mia | (cab or {}))
                r = hilo.c.getresponse()
                if destino and r.status == 200:
                    with open(destino, "wb") as f:
                        while t := r.read(MB):
                            f.write(t)
                    return 200, b""
                estado, texto = r.status, r.read()
                if estado == 403 and metodo != "GET" and renovado < 3:
                    renovado += 1
                    self.permiso(mia.get("X-CSRF-Token"))
                    continue
                return estado, texto
            except OSError as e:
                hilo.c, intento = None, intento + 1
                if intento >= 3:
                    return 0, repr(e).encode()
                time.sleep(intento)
            except http.client.HTTPException as e:
                hilo.c, intento = None, intento + 1
                if intento >= 3:
                    return 0, repr(e).encode()
                time.sleep(intento)

    def enviar(self, ruta, archivos, campo, espera=900):
        """Un formulario con archivos: [(nombre, local, desde, cuantos bytes)]. Se lee del disco según se manda."""
        b = "smash4" + uuid.uuid4().hex
        cabezas = [(f"--{b}\r\nContent-Disposition: form-data; name=\"{campo}\"; filename=\"{n}\"\r\n"
                    "Content-Type: application/octet-stream\r\n\r\n").encode("utf-8") for n, *_ in archivos]
        fin = f"--{b}--\r\n".encode()

        def cuerpo():
            for cabeza, (_, local, desde, falta) in zip(cabezas, archivos):
                yield cabeza
                with open(local, "rb") as f:
                    f.seek(desde)
                    while falta > 0 and (t := f.read(min(MB, falta))):
                        falta -= len(t)
                        yield t
                yield b"\r\n"
            yield fin
        largo = sum(len(c) + a[3] + 2 for c, a in zip(cabezas, archivos)) + len(fin)
        return self.pedir("POST", ruta, cuerpo, {"Content-Type": f"multipart/form-data; boundary={b}", "Content-Length": str(largo)}, espera)

    def paquetes(self):
        estado, texto = self.pedir("GET", "/api/app/packagemanager/packages")
        if estado != 200:
            sys.exit(f"El portal no da la lista de programas: HTTP {estado}")
        return json.loads(texto)["InstalledPackages"]


def familia(completo):
    """Smash4-Recomp_0.4.0.0_x64__hash -> Smash4-Recomp_hash: lo que no cambia de una versión a otra."""
    partes = completo.split("_")
    return f"{partes[0]}_{partes[-1]}"


class Juego:
    """El paquete instalado: su nombre completo cambia con cada versión, así que se busca."""

    def __init__(self, portal, nombre):
        self.p = portal
        completo = lambda x: x["PackageFullName"]
        mios = [x for x in portal.paquetes() if nombre.lower() in (completo(x).split("_")[0].lower(), familia(completo(x)).lower())]
        if len(familias := sorted({familia(completo(x)) for x in mios})) > 1:
            sys.exit("Hay varios: elige uno con --paquete " + " | ".join(familias))
        # recién actualizado, la consola enseña a la vez la versión vieja y la nueva: vale la más alta
        mio = max(mios, key=lambda x: [int(n) for n in completo(x).split("_")[1].split(".")], default={})
        self.pfn, self.id = mio.get("PackageFullName"), mio.get("PackageRelativeId")

    def exige(self):
        if not self.pfn:
            sys.exit("El juego no está instalado en esa consola: primero, consola.py <ip> instalar <paquete.msix>")
        return self

    def url(self, que, carpeta, **mas):
        return (f"/api/filesystem/apps/{que}?knownfolderid=LocalAppData&packagefullname={q(self.pfn)}&path={q(carpeta)}"
                + "".join(f"&{k}={q(v)}" for k, v in mas.items()))

    def listar(self, carpeta):
        """{nombre: tamaño, o None si es una carpeta}. Vacío también cuando la carpeta no existe: el portal no lo distingue."""
        estado, texto = self.p.pedir("GET", self.url("files", carpeta))
        if estado != 200:
            return {}
        return {i["Name"]: None if i["Type"] & 16 else int(i["FileSize"]) for i in json.loads(texto).get("Items", [])}

    def crear(self, carpetas):
        """Crea cada carpeta con las de encima. Que el portal conteste 200 no quiere decir que la haya creado: se mira."""
        vistas = {}
        for carpeta in sorted(carpetas):
            padre = JUEGO
            for hija in [x for x in carpeta[len(JUEGO):].split("\\") if x]:
                if padre not in vistas:
                    vistas[padre] = {n for n, t in self.listar(padre).items() if t is None}
                if hija not in vistas[padre]:
                    codigo, texto = self.p.pedir("POST", self.url("folder", padre, newfoldername=hija))
                    vistas[padre] = {n for n, t in self.listar(padre).items() if t is None}
                    if hija not in vistas[padre]:
                        sys.exit(f"No se ha podido crear {padre}\\{hija}: HTTP {codigo} {texto[:200]!r}")
                padre += "\\" + hija

    def quitar(self, carpeta, nombre):
        return self.p.pedir("DELETE", self.url("file", carpeta, filename=nombre))[0] == 200

    def abierto(self):
        """El nombre completo del que está corriendo, si lo hay. Se mira el ejecutable: el RuntimeBroker que acompaña al
        paquete tarda un cuarto de minuto más en irse."""
        estado, texto = self.p.pedir("GET", "/api/resourcemanager/processes")
        corren = [x["PackageFullName"] for x in json.loads(texto)["Processes"]
                  if x["ImageName"].lower() == "smash.exe" and x.get("PackageFullName")] if estado == 200 else []
        return next((c for c in corren if familia(c) == familia(self.pfn)), None)

    def abrir(self):
        estado, texto = self.p.pedir("POST", f"/api/taskmanager/app?appid={b64(self.id)}&package={b64(self.pfn)}")
        if estado != 200:
            sys.exit(f"La consola no lo abre: HTTP {estado} {texto.decode('utf-8', 'replace')[:300]}\n"
                     "Lo más corriente es que no haya ninguna sesión iniciada en la consola: se inicia con el mando.")

    def cerrar(self):
        self.p.pedir("DELETE", f"/api/taskmanager/app?appid={b64(self.id)}&package={b64(self.abierto() or self.pfn)}")
        for _ in range(20):
            if not self.abierto():
                return
            time.sleep(0.5)
        sys.exit("Sigue abierto: ciérralo desde la consola.")

    def libre(self):
        """Los bytes libres, que el juego apunta en espacio.txt cada vez que se abre. El portal no los da."""
        estado, texto = self.p.pedir("GET", self.url("file", JUEGO, filename="espacio.txt"))
        m = re.search(rb"Free:\s+([\d.]+) GiB", texto) if estado == 200 else None
        return int(float(m.group(1)) * 2**30) if m else None

    def preparar(self):
        """La carpeta del juego no existe hasta que se abre por primera vez."""
        if self.listar(JUEGO):
            return
        print("abriendo el juego una vez, para que cree su carpeta...")
        self.abrir()
        for _ in range(60):
            time.sleep(1)
            if "espacio.txt" in self.listar(JUEGO):
                break
        else:
            sys.exit("El juego no ha creado su carpeta. Ábrelo desde la consola y mira qué dice.")
        time.sleep(3)
        self.cerrar()


def estado(j):
    if not j.pfn:
        print("no está instalado")
        return
    print(j.pfn, "· abierto" if j.abierto() else "· cerrado")
    libre = j.libre()
    print("sitio libre la última vez que se abrió:", f"{libre / 2**30:.1f} GiB" if libre is not None else "aún no se ha abierto")
    hay = j.listar(JUEGO)
    print("volcado:", ", ".join(c for c in TITULOS if c in hay) or ("el que diga rutas.txt" if "rutas.txt" in hay else "sin subir"))


def instalar(p, msix, nombre):
    archivos = [msix] + ([VCLIBS] if os.path.exists(VCLIBS) else [])
    t0 = time.time()
    print("subiendo", ", ".join(os.path.basename(a) for a in archivos))
    codigo, texto = p.enviar(f"/api/app/packagemanager/package?package={q(os.path.basename(msix))}",
                             [(os.path.basename(a), a, 0, os.path.getsize(a)) for a in archivos], "package")
    if codigo not in (200, 202):
        sys.exit(f"La consola no lo acepta: HTTP {codigo} {texto.decode('utf-8', 'replace')[:300]}")
    while time.time() - t0 < 600:
        time.sleep(2)
        codigo, texto = p.pedir("GET", "/api/app/packagemanager/state")
        if codigo == 204:                   # todavía está en ello
            continue
        r = json.loads(texto) if texto.strip().startswith(b"{") else {}
        if codigo != 200 or not r.get("Success", True):
            sys.exit(f"No se ha instalado: {r.get('Reason') or r.get('CodeText') or texto.decode('utf-8', 'replace')[:300]}")
        break
    j = Juego(p, nombre)
    print(f"instalado en {time.time() - t0:.0f} s:", j.exige().pfn)


def volcado(j, origenes):
    piezas = []                             # (carpeta en la consola, nombre, archivo del PC, desde, bytes)
    for quien, origen in origenes.items():
        xml = os.path.join(origen, "code", "app.xml")
        if not os.path.exists(xml):
            sys.exit(f"{origen}\nno es un volcado descomprimido: tendría que tener dentro code, content y meta.")
        with open(xml, encoding="utf-8", errors="replace") as f:
            titulo = re.search(r"<title_id[^>]*>\s*([0-9A-Fa-f]+)", f.read())
        titulo = titulo.group(1).upper() if titulo else "(ninguno)"
        if titulo != TITULOS[quien]:
            sys.exit(f"{origen}\nes el título {titulo}, y para --{quien} hace falta {TITULOS[quien]} (la versión americana).")
        for raiz, carpetas, archivos in os.walk(origen):
            dentro = os.path.relpath(raiz, origen)
            if (quien, dentro) == ("game", "content"):      # los vídeos no se reproducen, y son 2,7 GiB
                carpetas[:] = [c for c in carpetas if c.lower() != "movie"]
            carpeta = "\\".join([JUEGO, quien] + ([] if dentro == "." else dentro.split(os.sep)))
            for a in archivos:
                local = os.path.join(raiz, a)
                largo = os.path.getsize(local)
                if largo <= TROZO:
                    piezas.append((carpeta, a, local, 0, largo))
                else:
                    piezas += [(carpeta, f"{a}.{i:03}", local, d, min(TROZO, largo - d)) for i, d in enumerate(range(0, largo, TROZO))]
    if j.abierto():
        sys.exit("El juego está abierto: ciérralo antes (consola.py <ip> cerrar).")
    j.preparar()

    carpetas = sorted({p[0] for p in piezas})
    j.crear(carpetas)

    def hay():
        with cf.ThreadPoolExecutor(8) as ex:
            return dict(zip(carpetas, ex.map(j.listar, carpetas)))
    antes = hay()
    faltan = sorted((p for p in piezas if antes[p[0]].get(p[1]) != p[4]), key=lambda p: -p[4])
    total, libre = sum(p[4] for p in faltan), j.libre()
    print(f"{len(piezas)} archivos, {sum(p[4] for p in piezas) / 2**30:.1f} GiB; por subir {len(faltan)}, {total / 2**30:.1f} GiB")
    if libre is not None and libre < total + 256 * MB and not any(antes.values()):
        sys.exit(f"No cabe: la última vez que se abrió el juego quedaban {libre / 2**30:.1f} GiB. Quita algo en Dev Home y ábrelo otra vez.")

    turno, en_vuelo, subidos, t0 = threading.Condition(), [0], [0, time.time()], time.time()

    @contextlib.contextmanager
    def cupo(n):
        with turno:
            turno.wait_for(lambda: en_vuelo[0] == 0 or en_vuelo[0] + n <= EN_VUELO)
            en_vuelo[0] += n
        try:
            yield
        finally:
            with turno:
                en_vuelo[0] -= n
                turno.notify_all()

    def subir(pieza):
        carpeta, nombre, local, desde, largo = pieza
        if nombre in antes[carpeta]:        # el portal no sobrescribe
            j.quitar(carpeta, nombre)
        for intento in range(5):
            with cupo(largo):
                codigo, texto = j.p.enviar(j.url("file", carpeta, extract="false"), [(nombre, local, desde, largo)], "file")
            if codigo == 200:
                with turno:
                    subidos[0] += largo
                    if time.time() - subidos[1] > 10:
                        subidos[1] = time.time()
                        ritmo = subidos[0] / (time.time() - t0)
                        print(f"   {subidos[0] / MB:7.0f} de {total / MB:.0f} MB · {ritmo / MB:.0f} MB/s · quedan {(total - subidos[0]) / ritmo / 60:.0f} min", flush=True)
                return None
            time.sleep(5 * (intento + 1))   # casi siempre es que está ocupada
        return f"{carpeta}\\{nombre}: HTTP {codigo} {texto[:200]!r}"
    with cf.ThreadPoolExecutor(6) as ex:
        fallos = [f for f in ex.map(subir, faltan) if f]

    ahora = hay()
    malas = [f"{c}\\{n}" for c, n, _, _, largo in piezas if ahora[c].get(n) != largo]
    for m in (fallos or malas)[:10]:
        print("  ", m)
    if malas:
        sys.exit(f"Faltan {len(malas)} de {len(piezas)}: repite la misma orden y sube solo esos.")
    print(f"está todo: {len(piezas)} archivos comprobados, {total / MB:.0f} MB en {(time.time() - t0) / 60:.1f} min")


def main():
    a = argparse.ArgumentParser(description="Habla con una Xbox en modo desarrollador por su Device Portal.")
    a.add_argument("ip", help="la IP de la consola, la que enseña Dev Home")
    a.add_argument("--paquete", default="Smash4-Recomp", help="el nombre del paquete, si no es el de fábrica")
    ordenes = a.add_subparsers(dest="orden", required=True)
    for o in ("estado", "abrir", "cerrar"):
        ordenes.add_parser(o)
    ordenes.add_parser("instalar").add_argument("msix")
    v = ordenes.add_parser("volcado")
    v.add_argument("--game", required=True)
    v.add_argument("--update", required=True)
    v.add_argument("--dlc")
    ordenes.add_parser("captura").add_argument("destino", nargs="?", default="captura.png")
    b = ordenes.add_parser("bajar")
    b.add_argument("archivo")
    b.add_argument("destino", nargs="?")
    s = ordenes.add_parser("poner")
    s.add_argument("archivo")
    s.add_argument("carpeta", nargs="?", default="")
    ordenes.add_parser("quitar").add_argument("archivo")
    o = a.parse_args()
    for f in (getattr(o, "msix", None), o.archivo if o.orden == "poner" else None):
        if f and not os.path.isfile(f):
            sys.exit(f"No está {f}")

    p = Portal(o.ip)
    if o.orden == "instalar":
        return instalar(p, o.msix, o.paquete)
    if o.orden == "captura":
        codigo, _ = p.pedir("GET", "/ext/screenshot?download=true", destino=o.destino)
        print(o.destino if codigo == 200 else f"no hay captura: HTTP {codigo}")
        return
    j = Juego(p, o.paquete)
    if o.orden == "estado":
        return estado(j)
    j.exige()
    if o.orden == "abrir":
        j.abrir()
        print("abierto")
    elif o.orden == "cerrar":
        j.cerrar()
        print("cerrado")
    elif o.orden == "volcado":
        volcado(j, {k: os.path.abspath(v) for k in TITULOS if (v := getattr(o, k))})
    elif o.orden == "poner":
        j.preparar()
        carpeta, nombre = "\\".join([JUEGO] + [x for x in re.split(r"[\\/]", o.carpeta) if x]), os.path.basename(o.archivo)
        j.crear([carpeta])
        if nombre in j.listar(carpeta):
            j.quitar(carpeta, nombre)
        codigo, texto = p.enviar(j.url("file", carpeta, extract="false"), [(nombre, o.archivo, 0, os.path.getsize(o.archivo))], "file")
        if codigo != 200 or j.listar(carpeta).get(nombre) != os.path.getsize(o.archivo):
            sys.exit(f"no ha entrado: HTTP {codigo} {texto[:200]!r}")
        print("puesto", nombre)
    else:                                   # bajar y quitar: la ruta puede llevar carpetas, como cache/shaders.list
        *dentro, nombre = [x for x in re.split(r"[\\/]", o.archivo) if x]
        carpeta = "\\".join([JUEGO] + dentro)
        if nombre not in j.listar(carpeta):
            sys.exit(f"En la consola no está {carpeta}\\{nombre}")
        if o.orden == "quitar":
            print("quitado" if j.quitar(carpeta, nombre) else "no se ha podido quitar")
        else:
            destino = o.destino or nombre
            codigo, texto = p.pedir("GET", j.url("file", carpeta, filename=nombre), destino=destino, espera=600)
            print(f"{destino}, {os.path.getsize(destino)} bytes" if codigo == 200 else f"no se ha podido bajar: HTTP {codigo}")


if __name__ == "__main__":
    sys.stdout.reconfigure(encoding="utf-8")
    main()
