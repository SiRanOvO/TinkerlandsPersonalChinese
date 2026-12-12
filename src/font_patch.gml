// SiRan‘s Presonal Chinese @VERSION@. Optional, guarded font supplement.
// Only called while refreshing Simplified Chinese, before checking each entry.
function ShusiranChinese_PatchFont(_name) {
    try {
        if (_name == "fontFusionHans") {
            var _id = asset_get_index("font_ttf_ensure");
            if (_id < 0) return;
            var _ensure = method(undefined, _id);
            _ensure(@CHINESE_GLYPHS@, _name);
        } else if (_name == "fontNewIngameTCH") ShusiranChinese_PatchZpix();
    } catch (_error) {
        show_debug_message("ShusiranChinese: optional font supplement disabled: " + string(_error));
    }
}

// Legacy installations use the bundled Zpix atlas.
function ShusiranChinese_PatchZpix() {
    if (variable_global_exists("__ShusiranFont")) return;
    var _function = asset_get_index("__scribble_get_font_data");
    if (_function < 0) return;
    var _get = method(undefined,_function);
    var _font = _get("fontNewIngameTCH");
    if (!is_struct(_font) || !variable_struct_exists(_font,"__glyph_data_grid") || !variable_struct_exists(_font,"__glyphs_map")) return;
    var _grid = _font.__glyph_data_grid;
    var _map = _font.__glyphs_map;
    if (!ds_exists(_grid,ds_type_grid) || !ds_exists(_map,ds_type_map)) return;
    var _reference = ds_map_find_value(_map,20013);
    var _rows = ds_grid_height(_grid);
    var _oldWidth = ds_grid_width(_grid);
    if (!is_real(_reference) || _reference<0 || _reference>=_oldWidth || _rows != 19) return;
    if (ds_grid_get(_grid,_reference,5) != 60 || ds_grid_get(_grid,_reference,6) != 68) return;
    var _glyphs = json_parse(@FONT_METRICS@);
    var _buffer = buffer_base64_decode(@FONT_ATLAS@);
    var _path = "shusiran-font-" + string(get_timer()) + ".png";
    buffer_save(_buffer,_path);
    buffer_delete(_buffer);
    var _sprite = sprite_add(_path,1,false,false,0,0);
    file_delete(_path);
    if (_sprite == -1) return;
    var _texture = sprite_get_texture(_sprite,0);
    var _uv = sprite_get_uvs(_sprite,0);
    var _sx = (_uv[2] - _uv[0]) / @FONT_ATLAS_WIDTH@;
    var _sy = (_uv[3] - _uv[1]) / @FONT_ATLAS_HEIGHT@;
    ds_grid_resize(_grid,_oldWidth + array_length(_glyphs),_rows);
    var _added = 0;
    for (var _i = 0; _i < array_length(_glyphs); _i++) {
        var _g = _glyphs[_i];
        if (ds_map_exists(_map,_g[1])) continue;
        var _column = _oldWidth + _added;
        for (var _r = 0; _r < _rows; _r++) {
            var _value = ds_grid_get(_grid,_reference,_r);
            ds_grid_set(_grid,_column,_r,_value);
        }
        ds_grid_set(_grid,_column,0,_g[0]);
        ds_grid_set(_grid,_column,1,_g[1]);
        ds_grid_set(_grid,_column,11,_texture);
        ds_grid_set(_grid,_column,12,_uv[0] + _g[2] * _sx);
        ds_grid_set(_grid,_column,13,_uv[0] + (_g[2] + 60) * _sx);
        ds_grid_set(_grid,_column,14,_uv[1] + _g[3] * _sy);
        ds_grid_set(_grid,_column,15,_uv[1] + (_g[3] + 68) * _sy);
        ds_map_add(_map,_g[1],_column);
        _added += 1;
    }
    ds_grid_resize(_grid,_oldWidth + _added,_rows);
    variable_global_set("__ShusiranFont", {sprite:_sprite,added:_added});
    show_debug_message("ShusiranChinese: @VERSION@, " + string(_added) + " glyphs added");
}
