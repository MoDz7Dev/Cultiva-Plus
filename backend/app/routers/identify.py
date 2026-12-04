"""POST /identify -> identifica la planta de una foto con Pl@ntNet."""

from __future__ import annotations

from fastapi import APIRouter, File, Form, HTTPException, UploadFile

from ..config import get_settings
from ..schemas import IdentificacionRespuesta
from ..services import plantnet

router = APIRouter(tags=["identificación"])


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

    tipo = (image.content_type or "").lower()
    if tipo and not tipo.startswith("image/"):
        raise HTTPException(
            status_code=400,
            detail="El archivo debe ser una imagen (jpg, png, webp...).",
        )

    contenido = await image.read()
    if not contenido:
        raise HTTPException(status_code=400, detail="La imagen está vacía.")

    limite = settings.max_upload_mb * 1024 * 1024
    if len(contenido) > limite:
        raise HTTPException(
            status_code=413,
            detail=f"La imagen supera el máximo de {settings.max_upload_mb} MB.",
        )

    resultado = await plantnet.identificar_planta(
        imagen=contenido,
        nombre_archivo=image.filename or "planta.jpg",
        organo=organ,
        tipo_contenido=tipo or "image/jpeg",
        idioma=lang,
        proyecto=project,
    )
    return IdentificacionRespuesta(**resultado)
