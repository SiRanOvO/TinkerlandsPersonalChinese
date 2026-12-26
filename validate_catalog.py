"""Validate source coverage, interpolation tokens, sentinels and numeric review."""
from collections import Counter
import re

TOKEN = re.compile(r'%[A-Za-z_]\w*%|\{[^{}]+\}|\|\|[^|]+\|\||\[[^\[\]]+\]')
NUMBER = re.compile(r'\d+(?:\.\d+)?')
# These are reviewed grammatical changes; no item stat was changed.
NUMBER_EXCEPTIONS = {
    'K_MENU_PROLOGUE_DESCRIPTION': '3 is written 三',
    'K_ITEM_NAME_T1NK3R_LAD_4000': '1 and 3 are leetspeak letters in the name',
    'K_ITEM_DESC_WITCH_ARMOR': 'Shared 20% is repeated for the two effects',
    'K_ITEM_DESC_DRUM': 'Each level is written 每1级',
    'K_ITEM_DESC_TOY_KNIFE': 'three is written 3',
    'K_ITEM_DESC_NIGHT_FLUTE': 'Each level is written 每1级',
    'K_ITEM_DESC_WOODEN_STRINGBOX': 'Each level is written 每1级',
    'K_BUFF_DESC_UNLIMITED_MP': 'No MP consumption is written 消耗为0',
    'K_ITEM_DESC_WORKING_TABLE_T1': 'T1 is written 一级',
    'K_ITEM_NAME_WORKING_TABLE_T1': 'T1 is written 一级',
}
# This item grants the native dev_buff (item 165 -> buff 53). The user's
# replacement removes its obsolete 25% description; accept only that exact text.
EXACT_NUMERIC_EXCEPTIONS = {
    'K_ITEM_DESC_CELERITY_RING': {
        'text': '获得开发者增益',
        'reason': 'native celerity_ring uses dev_buff.',
    },
}


def validate(source, target, effects):
    entries = {e['key']: e for e in source['entries']}
    assert target.keys() == entries.keys(), 'Catalog must cover every source text key'
    stats = {key: v['stats'] for key, v in effects.items() if 'stats' in v}
    for key, value in target.items():
        assert isinstance(value, str) and value, f'Empty/non-string text: {key}'
        assert '\ufffd' not in value and '\x00' not in value, f'Corrupt text: {key}'
        value.encode('utf-8', errors='strict')
        english = entries[key]['english']
        assert Counter(TOKEN.findall(english)) == Counter(TOKEN.findall(value)), f'Tokens changed: {key}'
        a = Counter(NUMBER.findall(TOKEN.sub('', english).replace('/n', ' ')))
        b = Counter(NUMBER.findall(TOKEN.sub('', value).replace('/n', ' ')))
        exact_exception = EXACT_NUMERIC_EXCEPTIONS.get(key, {}).get('text') == value
        if key in stats:
            actual = re.findall(r'\d+(?:\.\d+)?%?', TOKEN.sub('', value))
            assert actual == stats[key], f'Equipment values differ from verified effects: {key}'
        else:
            assert a == b or key in NUMBER_EXCEPTIONS or exact_exception, f'Unreviewed numeric difference: {key}'
        if english == 'Null':
            assert value == 'Null' or key == 'K_ITEM_NAME_NULL', f'Hidden sentinel changed: {key}'
        elif re.search('[A-Za-z]{3}', TOKEN.sub('', english)) and not re.search('[\u3400-\u9fff]', value):
            if key in ('K_CODEX_TAB_BOSSES', 'K_CODEX_KEYWORDS_BOSSES') and value == 'Boss':
                continue
            assert key in ('K_MENU_ONLINE_USE_STEAM', 'K_MENU_ONLINE_DIRECT_CONNECTION',
                           'K_EOS', 'K_GENERAL_AFFIX_LAYOUT'), f'Untranslated text: {key}'
