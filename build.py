"""Build the complete reviewed personal Chinese mod, without modifying the game."""
import argparse
import csv
import base64
import hashlib
import json
from pathlib import Path
import re
import zipfile

ROOT = Path(__file__).resolve().parent
VERSION = '1.1.1'
DISPLAY_NAME = 'SiRan‘s Presonal Chinese'
PACKAGE_NAME = f'{DISPLAY_NAME}_{VERSION}.zip'
LANGUAGES = ('english', 'spanish', 'french', 'german', 'portuguese', 'japanese',
             'korean', 'chinese_traditional', 'chinese_simplified', 'russian')


def native_text(value):
    # import_language preprocesses CSV rows before appending JSON mod rows.
    # Export the JSON rows in the same render-ready representation.
    value = value.replace('/n', '\n')
    for name, color in (('ltyellow', 6416382), ('yellow', 3452670), ('red', 3735756),
                        ('blue', 15449600), ('green', 4302419), ('white', 16777215)):
        value = value.replace('[#' + name + ']', '[d#' + str(color) + ']')
    return value


def read_data(name):
    return json.loads((ROOT / name).read_text(encoding='utf-8'))


def load_catalog(game):
    texts = {}
    for name, expected in read_data("data/languages.json").items():
        path = game / "languages" / (name + ".lang")
        if hashlib.sha256(path.read_bytes()).hexdigest() != expected:
            raise ValueError(f"Use Steam build 27119567 language files for this source snapshot: {name}")
        with path.open(encoding="utf-8-sig", newline="") as stream:
            reader = csv.reader(stream)
            next(reader)
            texts[name] = dict(reader)
    en, zh = texts["english"], texts["chinese_simplified"]
    keys = [k for k in en if not k.startswith(("Font_", "K_ITEM_GENDER_"))]
    for key, english, chinese in read_data("data/legacy.json"):
        keys.append(key)
        en[key], zh[key] = english, chinese
    entries = [{"key": k, "english": en[k], "chinese_simplified": zh[k]} for k in keys]
    target = {k: zh[k] for k in keys}
    for name in read_data("translations/index.json"):
        changes = read_data("translations/" + name)
        if changes.keys() - target.keys():
            raise ValueError(f"Unknown localization key in {name}")
        target.update(changes)
    return {"entries": entries}, target


def load_bindings():
    tables = {}
    for table, paths in read_data("bindings/index.json").items():
        tables[table] = [row for path in paths for row in read_data("bindings/" + path)]
    return tables


def load_effects():
    return {
        "checks": read_data("effects/checks.json"),
        "items": {key: value for path in read_data("effects/index.json")
                  for key, value in read_data("effects/" + path).items()},
    }


def legacy_atlas(archive):
    if archive is None:
        return (ROOT / "src/font_atlas.png").read_bytes()
    # Only the generated legacy glyph texture is imported. No code is executed.
    with zipfile.ZipFile(archive) as source:
        raw = json.loads(source.read("scripts/ShusiranChinese@main.json"))["code"]
    script = raw.replace("%$%", '"').replace("#$#", ",")
    start = script.split("buffer_base64_decode(", 1)[1]
    atlas = base64.b64decode(json.JSONDecoder().raw_decode(start)[0], validate=True)
    if hashlib.sha256(atlas).hexdigest() != "0fb2951c36e80464509d88394d1eb1fec76f62dfeb72e25cd65b1621cfba4a50":
        raise ValueError("Unexpected legacy glyph texture")
    return atlas


def build(game, archive):
    from validate_catalog import validate
    audit, translated = load_catalog(game)
    effects = load_effects()
    validate(audit, translated, effects["items"])
    atlas = legacy_atlas(archive)
    original = {e["key"]: e["chinese_simplified"] for e in audit["entries"]}
    patch = {k: v for k, v in translated.items() if v != original[k]}
    payloads = {language: {} for language in LANGUAGES}
    destination = ROOT / PACKAGE_NAME
    metrics = read_data("src/font_metrics.json")
    bindings = load_bindings()
    for table, entries in bindings.items():
        seen = set()
        for row_id, identity, path, key, kind in entries:
            assert isinstance(row_id, int) and row_id >= 0 and identity
            assert path and all(isinstance(n,int) and n>=0 for n in path)
            assert kind in ('text','index')
            assert (row_id, tuple(path)) not in seen
            seen.add((row_id, tuple(path)))
    item_keys = {row_id:[identity,key] for row_id,identity,path,key,kind in bindings['__DB_ITEM'] if path==[2] and kind=='text'}
    referenced = {int(i) for v in translated.values() for i in re.findall(r'\|\|Item(?:Icon)?:(\d+)\|\|',v)}
    references = {str(i):item_keys[i] for i in sorted(referenced)}
    # Resolve the owner by its internal name, never by a release-specific item ID.
    owners = {}
    for _, identity, path, key, _ in bindings['__DB_ITEM']:
        if path in ([19], [94]):
            owners.setdefault(key, []).append([identity, 32 if path == [19] else 55])
    for key, effect in effects['items'].items():
        # Shared descriptions must still be correct for every item that uses them.
        effect['owners'] = [[identity, effect.get('column', column)] for identity, column in owners[key]]
    bindings = {table: [[identity,path,key] for _,identity,path,key,kind in entries if kind=='text' and key in translated]
                for table,entries in bindings.items()}
    catalog = {e['key']: [native_text(translated[e['key']]), e['english'],
                          native_text(e['chinese_simplified']),
                          sorted({ord(c) for c in translated[e['key']] if ord(c)>=128})] for e in audit['entries']}
    script = (ROOT / 'src/font_patch.gml').read_text(encoding='utf-8')
    script += '\n' + (ROOT / 'src/runtime_adapter.gml').read_text(encoding='utf-8')
    labels = json.loads((ROOT / 'src/ui_labels.json').read_text(encoding='utf-8'))
    assert set(labels) == {'Instrument','Map','Rune','Contract','Mount'}
    assert all(isinstance(v, str) and v.strip() for v in labels.values())
    # The running game's preloaded characters may differ from this installation.
    glyphs = sorted({c for text in [*translated.values(), *labels.values()] for c in text if ord(c) >= 128})
    script = script.replace('@CHINESE_GLYPHS@', json.dumps(''.join(glyphs), ensure_ascii=False))
    script += '\n' + (ROOT / 'src/ui_label_patch.gml').read_text(encoding='utf-8')
    script = script.replace('@UI_LABELS@', json.dumps(json.dumps(labels, ensure_ascii=False), ensure_ascii=False))
    script = script.replace('@CACHE_BINDINGS@', json.dumps(json.dumps(bindings, ensure_ascii=False), ensure_ascii=False))
    script = script.replace('@EQUIPMENT@', json.dumps(json.dumps(effects), ensure_ascii=False))
    script = script.replace('@CATALOG@', json.dumps(json.dumps(catalog, ensure_ascii=False), ensure_ascii=False))
    script = script.replace('@ITEM_REFERENCES@', json.dumps(json.dumps(references, ensure_ascii=False), ensure_ascii=False))
    script = script.replace('@VERSION@', VERSION)
    script = script.replace('@FONT_ATLAS_WIDTH@', str(metrics['atlas_size'][0]))
    script = script.replace('@FONT_ATLAS_HEIGHT@', str(metrics['atlas_size'][1]))
    script = script.replace('@FONT_METRICS@', json.dumps(json.dumps(metrics['glyphs'], ensure_ascii=False), ensure_ascii=False))
    script = script.replace('@FONT_ATLAS@', json.dumps(base64.b64encode(atlas).decode('ascii')))
    script_key = 'ShusiranChinese@main'
    record = {'id': 65010, 'key': script_key, 'event': 'E_CS_EVENT.None',
              'code': script.replace(',', '#$#').replace('"', '%$%')}
    with zipfile.ZipFile(destination, 'w', zipfile.ZIP_DEFLATED) as archive:
        archive.comment = f'{DISPLAY_NAME} {VERSION}'.encode('utf-8')
        for language in LANGUAGES:
            info = zipfile.ZipInfo(language, (2026, 11, 13, 0, 0, 0))
            info.compress_type = zipfile.ZIP_DEFLATED
            archive.writestr(info, json.dumps(payloads[language], ensure_ascii=False))
        info = zipfile.ZipInfo('scripts/' + script_key + '.json', (2026, 11, 13, 0, 0, 0))
        info.compress_type = zipfile.ZIP_DEFLATED
        archive.writestr(info, json.dumps(record, ensure_ascii=False))
    with zipfile.ZipFile(destination) as archive:
        for language in LANGUAGES:
            assert json.loads(archive.read(language)) == payloads[language]
            assert payloads[language] == {}
        assert len(archive.namelist()) == 11
        restored = json.loads(archive.read('scripts/' + script_key + '.json'))['code']
        assert restored.replace('%$%', '"').replace('#$#', ',') == script
    print(f'{destination.name}: {len(translated)} reviewed, {len(patch)} replacements')
    return destination


if __name__ == "__main__":
    args = argparse.ArgumentParser(description=__doc__)
    args.add_argument("game", type=Path, help="Tinkerlands installation directory")
    args.add_argument("--atlas-from", type=Path, help="Release ZIP with the legacy glyph texture")
    options = args.parse_args()
    build(options.game, options.atlas_from)
