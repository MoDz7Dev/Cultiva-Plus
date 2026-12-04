"""Nombres familiares de cultivos para el agricultor.

Pl@ntNet ya devuelve nombres comunes en español cuando se pide `lang=es`,
pero suelen venir en **español de España** y a veces con nombres que aquí
nadie usa:

    Solanum tuberosum  ->  "Patata"          (en Latinoamérica: "Papa")
    Coffea arabica     ->  "Cafeto arábico"  (en la finca: "Café")
    Manihot esculenta  ->  "Yuca"            (bien, no se toca)

Este módulo hace dos cosas:

1. **Sobrescribe** esos casos con el nombre que usa de verdad un agricultor
   ([CULTIVOS] y [GENEROS_CULTIVO]).
2. Permite **marcar** qué especies son cultivos conocidos ([es_cultivo]),
   para que la app pueda destacarlo.

Solo se incluyen especies agrícolas de importancia en Latinoamérica.
"""

from __future__ import annotations

# ── Nombre científico (sin autor) -> nombre familiar ────────────────────
# Se busca primero aquí; si no está, se usa lo que devuelva Pl@ntNet.
CULTIVOS: dict[str, str] = {
    # ══ Tubérculos, raíces y rizomas ═══════════════════════════════════
    "Manihot esculenta": "Yuca",
    "Manihot utilissima": "Yuca",
    "Solanum tuberosum": "Papa",
    "Solanum andigenum": "Papa",
    "Solanum phureja": "Papa criolla",
    "Ipomoea batatas": "Batata",
    "Dioscorea alata": "Ñame",
    "Dioscorea rotundata": "Ñame",
    "Dioscorea esculenta": "Ñame",
    "Xanthosoma sagittifolium": "Bore",
    "Xanthosoma violaceum": "Bore",
    "Colocasia esculenta": "Malanga",
    "Arracacia xanthorrhiza": "Arracacha",
    "Ullucus tuberosus": "Ulluco",
    "Oxalis tuberosa": "Oca",
    "Tropaeolum tuberosum": "Mashua",
    "Canna edulis": "Achira",
    "Canna indica": "Achira",
    "Beta vulgaris": "Remolacha",
    "Daucus carota": "Zanahoria",
    "Raphanus sativus": "Rábano",
    "Brassica rapa": "Nabo",
    "Pachyrhizus erosus": "Jícama",

    # ══ Cereales y granos ══════════════════════════════════════════════
    "Zea mays": "Maíz",
    "Oryza sativa": "Arroz",
    "Triticum aestivum": "Trigo",
    "Triticum durum": "Trigo",
    "Hordeum vulgare": "Cebada",
    "Avena sativa": "Avena",
    "Sorghum bicolor": "Sorgo",
    "Sorghum vulgare": "Sorgo",
    "Chenopodium quinoa": "Quinua",
    "Amaranthus caudatus": "Amaranto",
    "Amaranthus cruentus": "Amaranto",
    "Amaranthus hypochondriacus": "Amaranto",
    "Pennisetum glaucum": "Mijo",
    "Eleusine coracana": "Mijo",
    "Fagopyrum esculentum": "Trigo sarraceno",

    # ══ Leguminosas ════════════════════════════════════════════════════
    "Phaseolus vulgaris": "Fríjol",
    "Phaseolus lunatus": "Fríjol lima",
    "Phaseolus coccineus": "Fríjol ayocote",
    "Vigna unguiculata": "Caupí",
    "Vigna radiata": "Fríjol mungo",
    "Pisum sativum": "Arveja",
    "Cicer arietinum": "Garbanzo",
    "Lens culinaris": "Lenteja",
    "Glycine max": "Soya",
    "Arachis hypogaea": "Maní",
    "Cajanus cajan": "Guandul",
    "Vicia faba": "Haba",
    "Lupinus mutabilis": "Chocho",

    # ══ Hortalizas y verduras ══════════════════════════════════════════
    "Solanum lycopersicum": "Tomate",
    "Lycopersicon esculentum": "Tomate",
    "Solanum betaceum": "Tomate de árbol",
    "Cyphomandra betacea": "Tomate de árbol",
    "Physalis peruviana": "Uchuva",
    "Solanum quitoense": "Lulo",
    "Solanum melongena": "Berenjena",
    "Capsicum annuum": "Pimentón",
    "Capsicum frutescens": "Ají",
    "Capsicum chinense": "Ají picante",
    "Capsicum baccatum": "Ají",
    "Cucumis sativus": "Pepino",
    "Cucumis melo": "Melón",
    "Citrullus lanatus": "Sandía",
    "Cucurbita maxima": "Ahuyama",
    "Cucurbita moschata": "Zapallo",
    "Cucurbita pepo": "Calabacín",
    "Lagenaria siceraria": "Totumo",
    "Sechium edule": "Guatila",
    "Abelmoschus esculentus": "Okra",
    "Brassica oleracea": "Repollo",
    "Brassica oleracea var. italica": "Brócoli",
    "Brassica oleracea var. botrytis": "Coliflor",
    "Brassica oleracea var. gongylodes": "Colinabo",
    "Brassica napus": "Nabo",
    "Lactuca sativa": "Lechuga",
    "Spinacia oleracea": "Espinaca",
    "Beta vulgaris subsp. vulgaris": "Acelga",
    "Allium cepa": "Cebolla",
    "Allium fistulosum": "Cebolla larga",
    "Allium sativum": "Ajo",
    "Allium ampeloprasum": "Puerro",
    "Allium schoenoprasum": "Cebollín",
    "Coriandrum sativum": "Cilantro",
    "Eryngium foetidum": "Cilantro cimarrón",
    "Petroselinum crispum": "Perejil",
    "Apium graveolens": "Apio",
    "Foeniculum vulgare": "Hinojo",
    "Asparagus officinalis": "Espárrago",
    "Zea mays var. saccharata": "Mazorca dulce",
    "Solanum muricatum": "Pepino dulce",
    "Cynara cardunculus": "Alcachofa",
    "Portulaca oleracea": "Verdolaga",
    "Chenopodium ambrosioides": "Paico",
    "Chamaemelum nobile": "Manzanilla",

    # ══ Frutales ═══════════════════════════════════════════════════════
    "Malus domestica": "Manzano",
    "Malus pumila": "Manzano",
    "Malus sylvestris": "Manzano silvestre",
    "Pyrus communis": "Peral",
    "Prunus persica": "Durazno",
    "Prunus domestica": "Ciruelo",
    "Prunus salicina": "Ciruelo",
    "Prunus armeniaca": "Albaricoquero",
    "Prunus avium": "Cerezo",
    "Prunus cerasus": "Cerezo ácido",
    "Cydonia oblonga": "Membrillo",
    "Eriobotrya japonica": "Níspero",
    "Vitis vinifera": "Uva",
    "Vitis labrusca": "Uva",
    "Citrus sinensis": "Naranjo",
    "Citrus × sinensis": "Naranjo",
    "Citrus limon": "Limonero",
    "Citrus × limon": "Limonero",
    "Citrus reticulata": "Mandarina",
    "Citrus × aurantiifolia": "Limero",
    "Citrus maxima": "Pomelo",
    "Citrus × paradisi": "Toronja",
    "Musa paradisiaca": "Plátano",
    "Musa × paradisiaca": "Plátano",
    "Musa acuminata": "Banano",
    "Musa sapientum": "Banano",
    "Musa balbisiana": "Plátano",
    "Mangifera indica": "Mango",
    "Persea americana": "Aguacate",
    "Carica papaya": "Papaya",
    "Ananas comosus": "Piña",
    "Psidium guajava": "Guayabo",
    "Psidium cattleianum": "Guayabo de Brasil",
    "Passiflora edulis": "Maracuyá",
    "Passiflora ligularis": "Granadilla",
    "Passiflora quadrangularis": "Badea",
    "Annona muricata": "Guanábana",
    "Annona squamosa": "Anón",
    "Annona cherimola": "Chirimoya",
    "Syzygium jambos": "Pomarrosa",
    "Syzygium aromaticum": "Clavero",
    "Spondias purpurea": "Ciruela roja",
    "Cocos nucifera": "Cocotero",
    "Theobroma cacao": "Cacao",
    "Theobroma grandiflorum": "Copuazú",
    "Coffea arabica": "Café",
    "Coffea canephora": "Café robusta",
    "Ficus carica": "Higuera",
    "Fragaria × ananassa": "Fresa",
    "Fragaria vesca": "Fresa silvestre",
    "Rubus glaucus": "Mora de Castilla",
    "Rubus fruticosus": "Mora",
    "Vaccinium corymbosum": "Arándano",
    "Chrysophyllum cainito": "Caimito",
    "Mammea americana": "Mamey",
    "Bactris gasipaes": "Chontaduro",
    "Opuntia ficus-indica": "Tuna",
    "Hylocereus undatus": "Pitahaya",
    "Averrhoa carambola": "Carambolo",
    "Tamarindus indica": "Tamarindo",
    "Solanum sessiliflorum": "Cocona",

    # ══ Industriales y oleaginosas ═════════════════════════════════════
    "Saccharum officinarum": "Caña de azúcar",
    "Saccharum spontaneum": "Caña de azúcar",
    "Gossypium hirsutum": "Algodón",
    "Gossypium barbadense": "Algodón",
    "Nicotiana tabacum": "Tabaco",
    "Hevea brasiliensis": "Caucho",
    "Elaeis guineensis": "Palma de aceite",
    "Ricinus communis": "Higuerilla",
    "Sesamum indicum": "Ajonjolí",
    "Helianthus annuus": "Girasol",
    "Linum usitatissimum": "Lino",
    "Cannabis sativa": "Cáñamo",
    "Jatropha curcas": "Piñón",
    "Bixa orellana": "Achiote",

    # ══ Forrajes y pastos ══════════════════════════════════════════════
    "Megathyrsus maximus": "Pasto guinea",
    "Panicum maximum": "Pasto guinea",
    "Urochloa brizantha": "Pasto brachiaria",
    "Urochloa decumbens": "Pasto brachiaria",
    "Urochloa humidicola": "Pasto aguadulce",
    "Cynodon dactylon": "Pasto bermuda",
    "Cynodon nlemfuensis": "Pasto estrella",
    "Cenchrus clandestinus": "Kikuyo",
    "Pennisetum clandestinum": "Kikuyo",
    "Lolium perenne": "Rye grass",
    "Medicago sativa": "Alfalfa",
    "Trifolium repens": "Trébol blanco",
    "Axonopus scoparius": "Pasto imperial",

    # ══ Aromáticas, medicinales y condimentos ══════════════════════════
    "Ocimum basilicum": "Albahaca",
    "Ocimum americanum": "Albahaca",
    "Mentha spicata": "Hierbabuena",
    "Mentha × piperita": "Menta",
    "Origanum vulgare": "Orégano",
    "Thymus vulgaris": "Tomillo",
    "Rosmarinus officinalis": "Romero",
    "Salvia officinalis": "Salvia",
    "Cymbopogon citratus": "Limoncillo",
    "Aloe vera": "Sábila",
    "Aloe arborescens": "Sábila",
    "Matricaria chamomilla": "Manzanilla",
    "Lippia citriodora": "Cidrón",
    "Zingiber officinale": "Jengibre",
    "Curcuma longa": "Cúrcuma",
    "Vanilla planifolia": "Vainilla",
    "Brosimum alicastrum": "Guáimaro",

    # ══ Árboles maderables y de sombrío ════════════════════════════════
    "Eucalyptus globulus": "Eucalipto",
    "Eucalyptus grandis": "Eucalipto",
    "Pinus patula": "Pino",
    "Cupressus lusitanica": "Ciprés",
    "Cedrela odorata": "Cedro",
    "Cordia alliodora": "Nogal cafetero",
    "Tabebuia rosea": "Guayacán",
    "Handroanthus chrysanthus": "Guayacán",
    "Delonix regia": "Flamboyán",
    "Azadirachta indica": "Neem",
    "Inga edulis": "Guamo",
    "Inga densiflora": "Guamo",
    "Erythrina poeppigiana": "Búcaro",
    "Alnus acuminata": "Aliso",
    "Gmelina arborea": "Gmelina",
    "Tectona grandis": "Teca",
    "Swietenia macrophylla": "Caoba",
    "Bambusa vulgaris": "Bambú",
    "Guadua angustifolia": "Guadua",
}

# ── Respaldo por GÉNERO ────────────────────────────────────────────────
# Solo géneros donde todas las especies importantes son el mismo cultivo.
# A propósito NO están: Manihot (tiene yucas silvestres), Ipomoea (600
# especies, casi todas campanillas silvestres), Solanum (papa/tomate/
# berenjena), Cucumis, Citrullus ni Brassica.
GENEROS_CULTIVO: dict[str, str] = {
    "Zea": "Maíz",
    "Oryza": "Arroz",
    "Triticum": "Trigo",
    "Hordeum": "Cebada",
    "Avena": "Avena",
    "Sorghum": "Sorgo",
    "Coffea": "Café",
    "Theobroma": "Cacao",
    "Ananas": "Piña",
    "Mangifera": "Mango",
    "Carica": "Papaya",
    "Musa": "Plátano",
    "Saccharum": "Caña de azúcar",
    "Sesamum": "Ajonjolí",
    "Curcuma": "Cúrcuma",
    "Zingiber": "Jengibre",
    "Vanilla": "Vainilla",
    "Aloe": "Sábila",
    "Dioscorea": "Ñame",
    "Arracacia": "Arracacha",
    "Xanthosoma": "Bore",
    "Colocasia": "Malanga",
    "Daucus": "Zanahoria",
    "Lactuca": "Lechuga",
    "Spinacia": "Espinaca",
    "Coriandrum": "Cilantro",
    "Petroselinum": "Perejil",
    "Asparagus": "Espárrago",
    "Sechium": "Guatila",
    "Abelmoschus": "Okra",
    "Linum": "Lino",
    "Bixa": "Achiote",
    "Tamarindus": "Tamarindo",
    "Eucalyptus": "Eucalipto",
    "Cupressus": "Ciprés",
    "Cedrela": "Cedro",
    "Delonix": "Flamboyán",
    "Tectona": "Teca",
    "Bambusa": "Bambú",
    "Guadua": "Guadua",
    "Medicago": "Alfalfa",
    "Cymbopogon": "Limoncillo",
    "Ocimum": "Albahaca",
}

# Rangos taxonómicos que quitamos para poder comparar con el diccionario.
_RANGOS = ("var.", "subsp.", "ssp.", "f.", "cv.")


def _limpiar(nombre: str | None) -> str:
    """Normaliza espacios y el signo de híbrido, para poder comparar."""
    if not nombre:
        return ""
    return " ".join(nombre.split()).replace(" x ", " × ")


def _sin_rango(nombre: str) -> str:
    """Quita el rango: "Brassica oleracea var. italica" -> "Brassica oleracea"."""
    for marca in _RANGOS:
        if f" {marca} " in f" {nombre} ":
            return nombre.split(f" {marca} ")[0].strip()
    return nombre


def nombre_familiar(nombre_cientifico: str | None) -> str | None:
    """Nombre de cultivo reconocible, o `None` si no lo conocemos.

    Prueba por orden:
      1. El nombre completo .............. "Solanum tuberosum"
      2. Sin el rango .................... "Brassica oleracea var. italica"
      3. Sin la "×" de híbrido ........... "Citrus × sinensis" -> "Citrus sinensis"
      4. El género (solo los seguros) .... "Coffea arabica" -> "Café"
    """
    clave = _limpiar(nombre_cientifico)
    if not clave:
        return None

    for candidato in (clave, _sin_rango(clave)):
        if candidato in CULTIVOS:
            return CULTIVOS[candidato]

        # Los híbridos vienen con y sin la "×".
        sin_hibrido = candidato.replace(" × ", " ")
        if sin_hibrido in CULTIVOS:
            return CULTIVOS[sin_hibrido]

    genero = _sin_rango(clave).split(" ")[0]
    return GENEROS_CULTIVO.get(genero)


def es_cultivo(nombre_cientifico: str | None) -> bool:
    """¿Es una especie agrícola conocida?"""
    return nombre_familiar(nombre_cientifico) is not None


def elegir_nombre(
    nombre_cientifico: str | None, comunes: list[str]
) -> tuple[str | None, list[str]]:
    """Elige el nombre que verá el agricultor.

    Devuelve `(nombre_principal, otros_nombres)`.

    Prioridad:
      1. El nombre del diccionario: es el que usa de verdad la gente del campo.
      2. El primer nombre común de Pl@ntNet (ya viene en español con `lang=es`).
      3. `None`: la app mostrará el nombre científico como título.
    """
    familiar = nombre_familiar(nombre_cientifico)

    if familiar:
        # Dejamos los demás como "también conocido como".
        otros = [c.strip() for c in comunes if c and c.strip().lower() != familiar.lower()]
        return familiar, otros

    limpios = [c.strip() for c in comunes if c and c.strip()]
    if not limpios:
        return None, []

    return limpios[0], limpios[1:]
