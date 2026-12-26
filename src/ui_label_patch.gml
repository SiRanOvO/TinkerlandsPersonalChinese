// Only redirect complete native render strings. Never edit gameplay fields.
function ShusiranChinese_Alias(_s,_dict,_scribble,_raw,_text) {
    var _original = _scribble(_raw);
    if (_original.__text != _raw) return;
    var _translated = _scribble(_text);
    var _key = _raw + ":default";
    var _originalRef = variable_struct_get(_dict,_key);
    var _translatedRef = variable_struct_get(_dict,_text + ":default");
    if (!is_struct(_originalRef) || !is_struct(_translatedRef)) return;
    // Hold both elements strongly; Scribble itself caches weak refs.
    array_push(_s.aliases,{key:_key,original:_original,originalRef:_originalRef,translated:_translated});
    variable_struct_set(_dict,_key,_translatedRef);
}

// The statue tooltip is composed outside the language grid. Bind once per
// distinct live fuel cost, preserving the renderer's colour and sprite markup.
function ShusiranChinese_StatueLabels(_s,_dict,_scribble) {
    if (!variable_global_exists("__DB_INTERACTABLE")) return;
    var _rows=variable_global_get("__DB_INTERACTABLE");
    if (!is_array(_rows)) return;
    var _seen={};
    var _prefix="["+_s.font+"][d#14470080]";
    for (var _i=0;_i<array_length(_rows);_i++) {
        var _row=_rows[_i];
        if (!is_array(_row) || array_length(_row)<=82) continue;
        var _cost=_row[82];
        if (!(is_real(_cost)||is_int32(_cost)||is_int64(_cost)) || _cost<=0) continue;
        var _n=string(_cost);
        if (variable_struct_exists(_seen,_n)) continue;
        variable_struct_set(_seen,_n,true);
        var _fuel=_n+"[scale,4][sprItemMonsterFuel,0][/scale]";
        ShusiranChinese_Alias(_s,_dict,_scribble,_prefix+"Consumes "+_fuel+" to power up.",_prefix+"启动需要消耗"+_fuel+"。");
    }
}

function ShusiranChinese_SyncUILabels() {
    var _s = variable_global_get("__ShusiranUILabels");
    if (asset_get_index("__scribble_get_cache_state")<0 || asset_get_index("scribble")<0 || !variable_global_exists("__FONTS")) { _s.disabled=true; return; }
    var _get = method(undefined,asset_get_index("__scribble_get_cache_state"));
    var _cache = _get();
    if (!is_struct(_cache) || !variable_struct_exists(_cache,"__ecache_dict") || !is_struct(_cache.__ecache_dict)) { _s.disabled=true; return; }
    var _dict = _cache.__ecache_dict;
    for (var _i = 0; _i < array_length(_s.aliases); _i++) {
        var _a = _s.aliases[_i];
        var _current = variable_struct_get(_dict,_a.key);
        if (is_struct(_current) && variable_struct_exists(_current,"ref") && _current.ref == _a.translated) variable_struct_set(_dict,_a.key,_a.originalRef);
    }
    _s.aliases = [];
    _s.locale = variable_global_get("__LANG_ENUM");
    var _fonts = variable_global_get("__FONTS");
    if (!is_struct(_fonts) || !variable_struct_exists(_fonts,"normalString") || !variable_struct_exists(_fonts,"menuString")) { _s.disabled=true; return; }
    if (!is_string(_fonts.normalString) || !is_string(_fonts.menuString)) { _s.disabled=true; return; }
    _s.font = _fonts.normalString;
    if (ShusiranChinese_Locale() != "chinese_simplified") return;
    var _prefixes = ["", "[" + _fonts.normalString + "]"];
    if (_fonts.menuString != _fonts.normalString) array_push(_prefixes,"[" + _fonts.menuString + "]");
    var _scribble = method(undefined,asset_get_index("scribble"));
    var _labels = variable_struct_get_names(_s.labels);
    for (var _p = 0; _p < array_length(_prefixes); _p++) {
        for (var _i = 0; _i < array_length(_labels); _i++) {
            var _raw = _prefixes[_p] + _labels[_i];
            var _text = _prefixes[_p] + variable_struct_get(_s.labels,_labels[_i]);
            ShusiranChinese_Alias(_s,_dict,_scribble,_raw,_text);
        }
    }
    ShusiranChinese_StatueLabels(_s,_dict,_scribble);
    _s.cache = _dict;
}

OnModLoad(function() {
    variable_global_set("__ShusiranUILabels",{labels:json_parse(@UI_LABELS@),aliases:[],locale:-1,font:"",cache:undefined,disabled:false});
    try { ShusiranChinese_SyncUILabels(); }
    catch (_error) { variable_global_get("__ShusiranUILabels").disabled=true; show_debug_message("ShusiranChinese: category labels disabled safely: "+string(_error)); }
});

OnModUpdate(function() {
    var _s = variable_global_get("__ShusiranUILabels");
    if (_s.disabled) return;
    try {
    var _fonts = variable_global_get("__FONTS");
    if (_s.locale != variable_global_get("__LANG_ENUM") || _s.font != _fonts.normalString) {
        ShusiranChinese_SyncUILabels();
        return;
    }
    if (ShusiranChinese_Locale() != "chinese_simplified") return;
    var _get = method(undefined,asset_get_index("__scribble_get_cache_state"));
    var _cache = _get();
    var _dict = _cache.__ecache_dict;
    for (var _i = 0; _i < array_length(_s.aliases); _i++) {
        var _a = _s.aliases[_i];
        var _entry = variable_struct_get(_dict,_a.key);
        if (!is_struct(_entry) || !variable_struct_exists(_entry,"ref") || _entry.ref != _a.translated || !variable_struct_exists(_a.translated,"__flushed") || _a.translated.__flushed) {
            ShusiranChinese_SyncUILabels();
            return;
        }
    }
    } catch (_error) { _s.disabled=true; show_debug_message("ShusiranChinese: category labels disabled safely: "+string(_error)); }
});
