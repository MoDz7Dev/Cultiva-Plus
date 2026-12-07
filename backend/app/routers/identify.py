"""POST /identify -> identifica la planta de una foto con Pl@ntNet."""

from __future__ import annotations

from fastapi import APIRouter, File, Form, HTTPException, UploadFile

from ..config import get_settings
from ..schemas import IdentificacionRespuesta
from ..services import plantnet

router = APIRouter(tags=["identificación"])

# Tipos que el cliente puede mandar cuando no sabe el formato real.
_TIPOS_NEUTROS = {"", "application/octet-stream", "binary/octet-stream"}

# Firmas de archivo (magic numbers) de los formatos que acepta Pl@ntNet.
_FIRMAS = (
    (b"\xff\xd8\xff", "jpeg"),
    (b"\x89PNG\r\n\x1a\n", "png"),
    (b"GIF87a", "gif"),
    (b"GIF89a", "gif"),
    (b"BM", "bmp"),
)


def _formato_real(datos: bytes) -> str | None:
    """Detecta el formato por el contenido, no por el content-type del cliente."""
    for firma, nombre in _FIRMAS:
        if datos.startswith(firma):
            return nombre
    if datos[:4] == b"RIFF" and datos[8:12] == b"WEBP":
        return "webp"
    if datos[4:8] == b"ftyp" and datos[8:12] in {
        b"heic",
        b"heix",
        b"hevc",
        b"mif1",
        b"msf1",
    }:
        return "heic"
    return None


@router.post("/identify", response_model=IdentificacionRespuesta)
async def identificar(
    image: UploadFile = File(..., description="Foto de la planta a identificar"),
    organ: str = Form(
        "auto", description="Parte de la planta: auto | leaf | flower | fruit | bark | habit"
    ),
    lang: str = Form(
        "es", description="Idioma de los nombres comunes: es | en | fr"
    ),
    project: str = Form(
        "all",
        description="Modelo de Pl@ntNet: all | useful | weeds | k-world-flora",
    ),
) -> IdentificacionRespuesta:
    """Recibe una imagen y devuelve las especies más probables."""
    settings = get_settings()

    contenido = await image.read()
    if not contenido:
        raise HTTPException(status_code=400, detail="La imagen está vacía.")

    # 1) El content-type es sólo una pista: muchos clientes (Flutter, curl,
    #    navegadores) mandan application/octet-stream aunque sea un JPG.
    tipo = (image.content_type or "").lower()

    # 2) Manda el contenido: si los bytes son de una imagen, pasa.
    formato = _formato_real(contenido)
    if formato is None and not tipo.startswith("image/"):
        raise HTTPException(
            status_code=400,
            detail=(
                "El archivo no parece una imagen válida (jpg, png, webp...). "
                f"Se recibió: {tipo or 'sin tipo'}."
            ),
        )

    limite = settings.max_upload_mb * 1024 * 1024
    if len(contenido) > limite:
        raise HTTPException(
            status_code=413,
            detail=f"La imagen supera el máximo de {settings.max_upload_mb} MB.",
        )

    resultado = await plantnet.identificar_planta(
        imagen=contenido,
        nombre_archivo=image.filename or f"planta.{formato or 'jpg'}",
        organo=organ,
        tipo_contenido=tipo if tipo.startswith("image/") else f"image/{formato or 'jpeg'}",
        idioma=lang,
        proyecto=project,
    )
    return IdentificacionRespuesta(**resultado)
