"""Pruebas del diccionario de nombres familiares de cultivos.

Lo que se comprueba: que el agricultor vea "Papa" y no "Patata", que las
especies silvestres NO hereden el nombre del cultivo, y que las que no
conocemos se queden con el nombre que devuelve Pl@ntNet.
"""

from __future__ import annotations

from app.data import nombres_cultivos as nc


def test_usa_el_nombre_del_agricultor_y_no_el_de_espana() -> None:
    # Pl@ntNet devuelve "Patata" (España); en la finca se dice "Papa".
    nombre, otros = nc.elegir_nombre("Solanum tuberosum", ["Patata", "Papa"])
    assert nombre == "Papa"
    assert "Patata" in otros


def test_yuca_se_reconoce_por_su_nombre_comun() -> None:
    nombre, otros = nc.elegir_nombre(
        "Manihot esculenta", ["Yuca", "Guacamote", "Mandioca"]
    )
    assert nombre == "Yuca"
    assert otros == ["Guacamote", "Mandioca"]
    assert nc.es_cultivo("Manihot esculenta")


def test_especies_desconocidas_usan_el_nombre_de_plantnet() -> None:
    nombre, otros = nc.elegir_nombre(
        "Monstera deliciosa", ["Monstera", "Costilla de Adán"]
    )
    assert nombre == "Monstera"
    assert otros == ["Costilla de Adán"]
    assert not nc.es_cultivo("Monstera deliciosa")


def test_una_especie_silvestre_no_hereda_el_nombre_del_cultivo() -> None:
    # Manihot aesculifolia es una yuca SILVESTRE: no debe llamarse "Yuca".
    assert nc.nombre_familiar("Manihot aesculifolia") is None
    # Y tampoco las 600 especies de Ipomoea deben ser "Batata".
    assert nc.nombre_familiar("Ipomoea nil") is None
    # Ni cualquier Solanum debe ser "Papa" (ahí están el tomate y la berenjena).
    assert nc.nombre_familiar("Solanum nigrum") is None


def test_ignora_el_rango_taxonomico_y_el_signo_de_hibrido() -> None:
    assert nc.nombre_familiar("Brassica oleracea var. italica") == "Brócoli"
    assert nc.nombre_familiar("Citrus x sinensis") == "Naranjo"
    assert nc.nombre_familiar("Musa × paradisiaca") == "Plátano"


def test_respaldo_por_genero_cuando_la_especie_no_esta() -> None:
    assert nc.nombre_familiar("Coffea arabica") == "Café"
    assert nc.nombre_familiar("Coffea canephora") == "Café robusta"


def test_sin_nombres_comunes_devuelve_none() -> None:
    nombre, otros = nc.elegir_nombre("Especie ignota", [])
    assert nombre is None
    assert otros == []
