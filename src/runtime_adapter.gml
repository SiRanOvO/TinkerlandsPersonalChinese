// SiRan‘s Presonal Chinese @VERSION@. Capabilities and content, not build IDs.
// Keep native key indices intact. Incompatible entries retain native text.
function ShusiranChinese_ReadEnglish() {
    if (!file_exists("languages/english.lang")) return undefined;
    var _f=file_text_open_read("languages/english.lang");
    var _result={}; var _cells=[]; var _cell=""; var _quoted=false;
    while (!file_text_eof(_f)) {
      var _text=file_text_read_string(_f)+"\n"; file_text_readln(_f); var _length=string_length(_text);
      for (var _i=1;_i<=_length;_i++) {
        var _c=string_char_at(_text,_i);
        if (_i==1 && ord(_c)==65279) continue;
        if (_c=="\"") {
            if (_quoted && string_char_at(_text,_i+1)=="\"") { _cell+="\""; _i+=1; }
            else _quoted=!_quoted;
        } else if (!_quoted && (_c=="," || _c=="\n")) {
            array_push(_cells,_cell); _cell="";
            if (_c=="\n") {
                if (array_length(_cells)>=2 && string_pos("K_",_cells[0])==1) variable_struct_set(_result,_cells[0],_cells[1]);
                _cells=[];
            }
        } else if (_c!="\r") _cell+=_c;
      }
    }
    file_text_close(_f);
    if (_quoted) return undefined;
    return _result;
}

function ShusiranChinese_Locale() {
    if (!variable_global_exists("__LANG_ENUM") || !variable_global_exists("__ALL_LANGS__")) return "";
    var _id=variable_global_get("__LANG_ENUM"); var _all=variable_global_get("__ALL_LANGS__");
    if (!is_array(_all) || !(is_real(_id)||is_int32(_id)||is_int64(_id)) || _id<0 || _id>=array_length(_all)) return "";
    return _all[_id];
}

function ShusiranChinese_Grid() {
    if (!variable_global_exists("__LANG") || !variable_global_exists("E_LANG_KEY")) return undefined;
    var _g=variable_global_get("__LANG");
    if (!ds_exists(_g,ds_type_grid) || ds_grid_width(_g)!=2) return undefined;
    if (!is_struct(variable_global_get("E_LANG_KEY"))) return undefined;
    return _g;
}

function ShusiranChinese_Index(_grid,_keys,_key) {
    if (!variable_struct_exists(_keys,_key)) return -1;
    var _s=variable_global_get("__ShusiranTextCaches");
    if (!variable_struct_exists(_s.indices,_key)) return -1;
    var _id=variable_struct_get(_s.indices,_key);
    if (!(is_real(_id)||is_int32(_id)||is_int64(_id)) || _id!=floor(_id) || _id<0 || _id>=ds_grid_height(_grid)) return -1;
    if (ds_grid_get(_grid,0,_id)!=_key || !is_string(ds_grid_get(_grid,1,_id))) return -1;
    return _id;
}

function ShusiranChinese_RowMap(_db) {
    var _map={}; if (!is_array(_db)) return _map;
    for (var _i=0;_i<array_length(_db);_i++) {
        var _r=_db[_i];
        if (!is_array(_r) || array_length(_r)<2 || !is_string(_r[1])) continue;
        if (variable_struct_exists(_map,_r[1])) variable_struct_set(_map,_r[1],-1);
        else variable_struct_set(_map,_r[1],_i);
    }
    return _map;
}

function ShusiranChinese_References(_s,_text,_render) {
    if (string_pos("||",_text)==0) return _text;
    if (!variable_global_exists("__DB_ITEM")) return undefined;
    var _db=variable_global_get("__DB_ITEM"); if (!is_array(_db)) return undefined;
    var _out="";
    while (string_pos("||",_text)>0) {
        var _start=string_pos("||",_text);
        _out+=string_copy(_text,1,_start-1); _text=string_delete(_text,1,_start+1);
        var _end=string_pos("||",_text); if (_end==0) return undefined;
        var _token=string_copy(_text,1,_end-1); _text=string_delete(_text,1,_end+1);
        var _iconOnly=string_pos("ItemIcon:",_token)==1;
        if (!_iconOnly && string_pos("Item:",_token)!=1) return undefined;
        var _old=string_delete(_token,1,_iconOnly ? 9 : 5);
        if (!variable_struct_exists(_s.references,_old)) return undefined;
        var _ref=variable_struct_get(_s.references,_old);
        if (!variable_struct_exists(_s.items,_ref[0])) return undefined;
        var _id=variable_struct_get(_s.items,_ref[0]);
        if (_id<0 || _id>=array_length(_db)) return undefined;
        var _row=_db[_id];
        if (!is_array(_row) || array_length(_row)<=5 || _row[0]!=_id || _row[1]!=_ref[0] || !is_string(_row[2])) return undefined;
        if (!_render) {
            _out+="||"+(_iconOnly ? "ItemIcon:" : "Item:")+string(_id)+"||";
        } else {
            if (!(is_real(_row[5])||is_int32(_row[5])||is_int64(_row[5])||typeof(_row[5])=="ref")) return undefined;
            if (!sprite_exists(_row[5])) return undefined;
            var _icon="[scale,4]["+sprite_get_name(_row[5])+",0][/scale]";
            var _name=_row[2];
            if (variable_struct_exists(_s.active,_ref[1])) _name=variable_struct_get(_s.active,_ref[1]);
            _out+=_icon+(_iconOnly ? "" : " "+_name);
        }
    }
    return _out+_text;
}

function ShusiranChinese_GlyphMap() {
    if (!variable_global_exists("__FONTS") || asset_get_index("__scribble_get_font_data")<0) return undefined;
    var _fonts=variable_global_get("__FONTS");
    if (!is_struct(_fonts) || !variable_struct_exists(_fonts,"normalString") || !is_string(_fonts.normalString)) return undefined;
    try {
        var _get=method(undefined,asset_get_index("__scribble_get_font_data")); var _font=_get(_fonts.normalString);
        if (!is_struct(_font) || !variable_struct_exists(_font,"__glyphs_map")) return undefined;
        var _map=_font.__glyphs_map;
        if (ds_exists(_map,ds_type_map)) {
            ShusiranChinese_PatchFont(_fonts.normalString);
            return _map;
        }
    } catch (_error) { return undefined; }
    return undefined;
}

function ShusiranChinese_PathGet(_row,_path) {
    var _v=_row;
    for (var _i=0;_i<array_length(_path);_i++) {
        var _p=_path[_i];
        if (!is_array(_v) || _p<0 || _p>=array_length(_v)) return undefined;
        _v=_v[_p];
    }
    return _v;
}

// Check each shared description, including per-hit chance and duration where listed.
function ShusiranChinese_EquipmentMatches(_s,_effect,_buffs) {
    if (!is_array(_buffs)) return false;
    var _ammo=variable_struct_exists(_effect,"ammo");
    var _map=_ammo ? _s.ammo : _s.items;
    var _db=variable_global_get(_ammo ? "__DB_AMMO" : "__DB_ITEM");
    for (var _i=0;_i<array_length(_effect.owners);_i++) {
        var _owner=_effect.owners[_i];
        var _id=variable_struct_get(_map,_ammo ? _effect.ammo : _owner[0]);
        if (is_undefined(_id) || _id<0) return false;
        if (_ammo && ShusiranChinese_PathGet(_db,[_id,47])!=variable_struct_get(_s.items,_owner[0])) return false;
        var _links=ShusiranChinese_PathGet(_db,[_id,_owner[1]]);
        if (!ShusiranChinese_EffectsMatch(_s,_effect,_buffs,_links)) return false;
    }
    if (variable_struct_exists(_effect,"pickup")) {
        var _pickup=_effect.pickup;
        var _projectile=variable_struct_get(_s.ammo,_pickup.ammo);
        if (is_undefined(_projectile) || _projectile<0) return false;
        var _effects=ShusiranChinese_PathGet(variable_global_get("__DB_AMMO"),[_projectile,_pickup.column]);
        if (!ShusiranChinese_EffectsMatch(_s,_pickup,_buffs,_effects)) return false;
    }
    return true;
}

function ShusiranChinese_EffectsMatch(_s,_effect,_buffs,_links) {
    if (!is_array(_links) || array_length(_links)!=array_length(_effect.buffs)) return false;
    var _seen={};
    for (var _i=0;_i<array_length(_links);_i++) {
        var _index=ShusiranChinese_PathGet(_links,[_i,0]);
        if (!(is_real(_index)||is_int32(_index)||is_int64(_index)) || _index!=floor(_index)) return false;
        var _row=ShusiranChinese_PathGet(_buffs,[_index]);
        var _name=ShusiranChinese_PathGet(_row,[1]);
        if (!is_string(_name) || variable_struct_exists(_seen,_name)) return false;
        variable_struct_set(_seen,_name,true);
        if (variable_struct_exists(_effect,"hit")) {
            var _hit=variable_struct_get(_effect.hit,_name);
            if (is_undefined(_hit) || ShusiranChinese_PathGet(_links,[_i,1])!=_hit[0]
                || ShusiranChinese_PathGet(_links,[_i,2])!=_hit[1]) return false;
        }
        var _checks=variable_struct_get(_s.equipment.checks,_name);
        if (is_undefined(_checks)) continue;
        for (var _j=0;_j<array_length(_checks);_j++) {
            var _path=_checks[_j][0];
            var _actual=ShusiranChinese_PathGet(_row,[_path[0]]);
            for (var _n=1;_n<array_length(_path);_n++) {
                if (is_string(_path[_n])) {
                    if (!is_struct(_actual)) return false;
                    _actual=variable_struct_get(_actual,_path[_n]);
                } else _actual=ShusiranChinese_PathGet(_actual,[_path[_n]]);
            }
            if (_actual!=_checks[_j][1]) return false;
        }
    }
    for (var _i=0;_i<array_length(_effect.buffs);_i++)
        if (!variable_struct_exists(_seen,_effect.buffs[_i])) return false;
    return true;
}

function ShusiranChinese_PathSet(_row,_path,_at,_text) {
    var _p=_path[_at];
    if (_at+1==array_length(_path)) _row[_p]=_text;
    else _row[_p]=ShusiranChinese_PathSet(_row[_p],_path,_at+1,_text);
    return _row;
}

// Native set tooltips keep a copy of the description for each member.
// A chestpiece can have several sets, distinguished by the final (owner) ID.
function ShusiranChinese_SyncSet(_map,_id,_row,_native,_previous,_wanted) {
    var _others=_row[56];
    if (!is_array(_others)) return;
    var _count=array_length(_others);
    for (var _i=0;_i<=_count;_i++) {
        var _member=(_i==_count) ? _id : ShusiranChinese_PathGet(_others,[_i,0]);
        if (is_undefined(_member)) continue;
        var _options=ds_map_find_value(_map,_member);
        if (!is_array(_options)) continue;
        for (var _j=0;_j<array_length(_options);_j++) {
            var _option=_options[_j];
            if (!is_struct(_option)) continue;
            var _parts=variable_struct_get(_option,"set");
            if (!is_array(_parts) || array_length(_parts)!=_count+1) continue;
            if (ShusiranChinese_PathGet(_parts,[_count,0])!=_id) continue;
            var _matches=true;
            for (var _k=0;_k<_count;_k++) {
                if (ShusiranChinese_PathGet(_parts,[_k,0])!=ShusiranChinese_PathGet(_others,[_k,0])) { _matches=false; break; }
            }
            if (!_matches) continue;
            var _text=variable_struct_get(_option,"description");
            if (is_string(_text) && (_text==_native || _text==_previous)) {
                variable_struct_set(_option,"description",_wanted);
            }
        }
    }
}

function ShusiranChinese_SyncTextCaches() {
    var _s=variable_global_get("__ShusiranTextCaches");
    var _grid=ShusiranChinese_Grid(); if (is_undefined(_grid)) return;
    var _keys=variable_global_get("E_LANG_KEY");
    var _sets=variable_global_exists("__SET_MAP__") ? variable_global_get("__SET_MAP__") : undefined;
    var _hasSets=!is_undefined(_sets) && ds_exists(_sets,ds_type_map);
    var _tables=variable_struct_get_names(_s.bindings); var _updated=0;
    for (var _t=0;_t<array_length(_tables);_t++) {
        var _table=_tables[_t]; if (!variable_global_exists(_table)) continue;
        var _db=variable_global_get(_table); if (!is_array(_db)) continue;
        var _map=(_table=="__DB_ITEM") ? _s.items : ShusiranChinese_RowMap(_db);
        var _bs=variable_struct_get(_s.bindings,_table);
        for (var _i=0;_i<array_length(_bs);_i++) {
            var _b=_bs[_i]; var _key=_b[2];
            if (!variable_struct_exists(_map,_b[0])) continue;
            var _id=variable_struct_get(_map,_b[0]); if (_id<0) continue;
            var _idx=ShusiranChinese_Index(_grid,_keys,_key); if (_idx<0) continue;
            var _row=_db[_id]; var _actual=ShusiranChinese_PathGet(_row,_b[1]);
            if (!is_string(_actual)) continue;
            var _slot=_table+":"+_b[0]+":"+json_stringify(_b[1]);
            var _previous=variable_struct_get(_s.written,_slot);
            // Other languages only release fields previously owned by this mod.
            if (!variable_struct_exists(_s.active,_key) && is_undefined(_previous)) continue;
            var _native=variable_struct_get(_s.original,_key); var _entry=variable_struct_get(_s.catalog,_key);
            // Match both identity and text. Do not touch index/number/script
            // columns or values belonging to another mod or a changed schema.
            if (_actual!=_native && _actual!=_previous && _actual!=_entry[1] && _actual!=_entry[2]) continue;
            var _wanted=ds_grid_get(_grid,1,_idx);
            if (_hasSets && _table=="__DB_ITEM" && _b[1][0]==94) {
                ShusiranChinese_SyncSet(_sets,_id,_row,_native,_previous,_wanted);
            }
            if (_actual!=_wanted) _db[_id]=ShusiranChinese_PathSet(_row,_b[1],0,_wanted);
            variable_struct_set(_s.written,_slot,_wanted); _updated+=1;
        }
        variable_global_set(_table,_db);
    }
    _s.updated=_updated;
}

function ShusiranChinese_Refresh() {
    var _s=variable_global_get("__ShusiranTextCaches"); var _grid=ShusiranChinese_Grid(); var _locale=ShusiranChinese_Locale();
    _s.locale=_locale; _s.active={}; _s.skipped={}; _s.anchor=-1; _s.updated=0;
    if (is_undefined(_grid) || _locale=="") { _s.disabled="language_layout"; return; }
    var _keys=variable_global_get("E_LANG_KEY"); var _names=variable_struct_get_names(_s.catalog);
    _s.indices={};
    for (var _i=0;_i<ds_grid_height(_grid);_i++) {
        var _key=ds_grid_get(_grid,0,_i); if (!is_string(_key)) continue;
        if (variable_struct_exists(_s.indices,_key)) variable_struct_set(_s.indices,_key,-1);
        else variable_struct_set(_s.indices,_key,_i);
    }
    // Restore only cells we still own, then reevaluate changed capabilities.
    for (var _i=0;_i<array_length(_s.cells);_i++) {
        var _c=_s.cells[_i]; var _id=variable_struct_get(_s.indices,_c[0]);
        if (is_undefined(_id)) continue;
        if (_id>=0 && ds_grid_get(_grid,1,_id)==_c[2]) ds_grid_set(_grid,1,_id,_c[1]);
    }
    _s.cells=[]; _s.original={}; _s.disabled=""; _s.grid=_grid; _s.height=ds_grid_height(_grid);
    _s.items=ShusiranChinese_RowMap(variable_global_exists("__DB_ITEM") ? variable_global_get("__DB_ITEM") : undefined);
    _s.itemCount=variable_global_exists("__DB_ITEM") && is_array(variable_global_get("__DB_ITEM")) ? array_length(variable_global_get("__DB_ITEM")) : -1;
    for (var _i=0;_i<array_length(_names);_i++) {
        var _key=_names[_i]; var _id=ShusiranChinese_Index(_grid,_keys,_key);
        if (_id<0) { variable_struct_set(_s.skipped,_key,"missing_key_or_changed_index"); continue; }
        variable_struct_set(_s.original,_key,ds_grid_get(_grid,1,_id));
    }
    if (_locale=="chinese_simplified") {
        if (!is_struct(_s.english)) _s.english=ShusiranChinese_ReadEnglish();
        var _buffs=variable_global_exists("__DB_BUFF") ? variable_global_get("__DB_BUFF") : undefined;
        _s.ammo=ShusiranChinese_RowMap(variable_global_exists("__DB_AMMO") ? variable_global_get("__DB_AMMO") : undefined);
        var _glyphs=ShusiranChinese_GlyphMap();
        for (var _i=0;_i<array_length(_names);_i++) {
            var _key=_names[_i]; if (!variable_struct_exists(_s.original,_key)) continue;
            var _entry=variable_struct_get(_s.catalog,_key); var _why="";
            var _source=ShusiranChinese_References(_s,_entry[1],false);
            if (is_undefined(_source)) _why="missing_or_ambiguous_item";
            else if (!is_struct(_s.english) || !variable_struct_exists(_s.english,_key)) _why="source_unavailable";
            else if (variable_struct_get(_s.english,_key)!=_source) _why="source_changed";
            if (_why=="" && variable_struct_exists(_s.equipment.items,_key)) {
                var _effect=variable_struct_get(_s.equipment.items,_key);
                if (!ShusiranChinese_EquipmentMatches(_s,_effect,_buffs)) _why="equipment_effect_changed";
            }
            if (_why=="") {
                if (is_undefined(_glyphs)) _why="font_layout";
                else for (var _j=0;_j<array_length(_entry[3]);_j++) {
                    if (!ds_map_exists(_glyphs,_entry[3][_j])) { _why="missing_glyph"; break; }
                }
            }
            if (_why=="") variable_struct_set(_s.active,_key,_entry[0]);
            else variable_struct_set(_s.skipped,_key,_why);
        }
        var _active=variable_struct_get_names(_s.active);
        for (var _i=0;_i<array_length(_active);_i++) {
            var _key=_active[_i]; var _text=ShusiranChinese_References(_s,variable_struct_get(_s.active,_key),true);
            if (is_undefined(_text)) {
                variable_struct_remove(_s.active,_key); variable_struct_set(_s.skipped,_key,"invalid_item_rendering"); continue;
            }
            var _id=ShusiranChinese_Index(_grid,_keys,_key); var _before=variable_struct_get(_s.original,_key);
            variable_struct_set(_s.active,_key,_text); ds_grid_set(_grid,1,_id,_text); array_push(_s.cells,[_key,_before,_text]);
            if (_s.anchor<0 && _before!=_text) { _s.anchor=_id; _s.anchorText=_text; }
        }
    }
    ShusiranChinese_SyncTextCaches();
    var _report={version:"@VERSION@",language:_locale,enabled:array_length(variable_struct_get_names(_s.active)),cached_fields:_s.updated,skipped:_s.skipped,disabled:_s.disabled};
    var _file=file_text_open_write("siran-chinese-compatibility.json");
    file_text_write_string(_file,json_stringify(_report)); file_text_close(_file);
    show_debug_message("ShusiranChinese: @VERSION@ "+_locale+" enabled="+string(_report.enabled)+" skipped="+string(array_length(variable_struct_get_names(_s.skipped)))+" cached="+string(_s.updated));
}

function ShusiranChinese_SafeRefresh() {
    try { ShusiranChinese_Refresh(); }
    catch (_error) {
        var _s=variable_global_get("__ShusiranTextCaches"); _s.disabled="adapter_exception"; _s.fault=true;
        show_debug_message("ShusiranChinese: adaptation stopped safely: "+string(_error));
    }
}

OnModLoad(function() {
    if (variable_global_exists("__ShusiranTextCaches")) return;
    variable_global_set("__ShusiranTextCaches",{catalog:json_parse(@CATALOG@),equipment:json_parse(@EQUIPMENT@),references:json_parse(@ITEM_REFERENCES@),bindings:json_parse(@CACHE_BINDINGS@),
        english:undefined,locale:"",grid:undefined,height:-1,itemCount:-1,active:{},skipped:{},original:{},written:{},cells:[],items:{},indices:{},anchor:-1,anchorText:"",updated:0,disabled:"",fault:false});
    variable_global_set("__ShusiranRefresh",function() { ShusiranChinese_SafeRefresh(); });
    ShusiranChinese_SafeRefresh();
});

OnModUpdate(function() {
    if (!variable_global_exists("__ShusiranTextCaches")) return;
    var _s=variable_global_get("__ShusiranTextCaches"); if (_s.fault) return;
    try {
        var _grid=ShusiranChinese_Grid(); var _locale=ShusiranChinese_Locale();
        if (is_undefined(_grid)) { _s.disabled="language_layout"; return; }
        var _changed=_s.grid!=_grid || _s.height!=ds_grid_height(_grid) || _s.locale!=_locale;
        if (!_changed && _s.anchor>=0 && _s.anchor<_s.height) _changed=ds_grid_get(_grid,1,_s.anchor)!=_s.anchorText;
        if (_changed) ShusiranChinese_SafeRefresh();
    } catch (_error) {
        _s.fault=true; _s.disabled="adapter_exception";
        show_debug_message("ShusiranChinese: update disabled safely: "+string(_error));
    }
});
