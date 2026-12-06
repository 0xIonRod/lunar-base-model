// Shared finish-authoring helpers: typed edit ops, presentation-study values
// and standard materials. Presentation study only: no measured optical or
// thermal flight properties.
fn add(parent,name,kind) {
    #{AddPrim:#{edit_target:"@root@",parent_path:parent,name:name,type_name:kind,reference:(),reference_prim_path:()}}
}
fn attr(path,name,kind,value) {
    #{SetAttribute:#{edit_target:"@root@",path:path,name:name,type_name:kind,value:value}}
}
fn binding(path,material) {
    #{SetRelationship:#{edit_target:"@root@",path:path,name:"material:binding",targets:[material]}}
}
fn study(name) {
    let configuration=#{insulationColor:"bodySkinDisplayColor",insulationShade:"busFoilValleyColor",
        insulationCrinkle:"busFoilCrinkleDensity",insulationFoldDepth:"busFoilFacetContrast",
        insulationSheen:"busFoilSheen",insulationVerticalScale:"busFoilAxialPatternScale"};
    if configuration[name]!=() {
        let model=sysml_requirements::model();
        let result=model.value("GriffinVisualConfigurationRequirements::GriffinVisualConfiguration::"+configuration[name]);
        if result==(){throw("Missing source-owned insulation appearance: "+name);}
        return result;
    }
    let m=sysml_model("twin:/requirements/griffin_presentation_study.sysml");
    let value=m.value("GriffinPresentationStudy::HardwareFinish::"+name);
    if value==(){throw("Missing presentation study datum: "+name);}
    value
}
fn color_text(value) {"("+value[0]+", "+value[1]+", "+value[2]+")"}
fn study_material(ops,root,name,prefix) {
    material(ops,root,name,color_text(study(prefix+"Color")),study(prefix+"Metallic").to_string(),study(prefix+"Roughness").to_string())
}
fn insulation_ops(shader) {
    let ops=[attr(shader,"inputs:foil_color","color3f",color_text(study("insulationColor"))),
             attr(shader,"inputs:shade_color","color3f",color_text(study("insulationShade")))];
    for item in [["crinkle","insulationCrinkle"],["facet_depth","insulationFoldDepth"],
                 ["sheen","insulationSheen"],["v_scale","insulationVerticalScale"]] {
        ops.push(attr(shader,"inputs:"+item[0],"float",study(item[1]).to_string()));
    }
    ops
}
fn material(ops,root,name,color,metallic,roughness) {
    let p=root+"/"+name;
    ops.push(add(root,name,"Material"));
    ops.push(add(p,"Surface","Shader"));
    ops.push(attr(p+"/Surface","info:id","token","\"UsdPreviewSurface\""));
    ops.push(attr(p+"/Surface","outputs:surface","token","\"\""));
    ops.push(attr(p+"/Surface","inputs:diffuseColor","color3f",color));
    ops.push(attr(p+"/Surface","inputs:metallic","float",metallic));
    ops.push(attr(p+"/Surface","inputs:roughness","float",roughness));
    ops.push(#{SetConnection:#{edit_target:"@root@",path:p,name:"outputs:surface",type_name:"token",sources:[p+"/Surface.outputs:surface"]}});
    ops
}
