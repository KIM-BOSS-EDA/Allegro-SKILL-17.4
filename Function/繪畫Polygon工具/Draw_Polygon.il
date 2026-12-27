g_kimboss_key       = "KIMBOSS"     ; 關鍵詞
g_kimboss_polylist  = nil

procedure(kimboss_Draw_Polygon( @key (poly nil) )
let((poly_list,PCB_LAYER,ST_LAYER,my_class,project1,project2)
    poly_list   = nil 
    PCB_LAYER   = "BOARD GEOMETRY"
    ST_LAYER    = "SUBSTRATE GEOMETRY"
    my_class    = nil
    ; ------------------------------->>【 辨別輸入屬性 】
    cond(
        (listp(poly)
            foreach(db poly
                if(axlIsPolyType(db) then poly_list = cons(db poly_list))
            )
        )
        (axlIsPolyType(poly),
            poly_list = cons(poly poly_list)
        )
    )

    if(not(poly_list) then error("No polygon find"))
    
    ; ------------------------------->>【 辨別當前開啟專案PCB/ST 】
    cond(
        (axlDesignType(t) == "BOARD"    , my_class = PCB_LAYER)
        (axlDesignType(t) == "MCM"      , my_class = ST_LAYER)
    )

    kimboss_Clear_Subclass()
    ; ------------------------------->>【 方案一 】.統一建立一個層放置polygon
    project1 = lambda(()
    prog((counter my_layer)
        counter     = 0
        my_layer    = sprintf(nil "%s/KIMBOSS",my_class)
        foreach(poly poly_list
            axlLayerCreateNonConductor(my_layer)
            axlDBCreateShape(poly t my_layer nil nil)
            axlVisibleLayer(my_layer t)
            axlVisibleUpdate(t)
        )
    ))

    ; ------------------------------->>【 方案二 】.一個 polygon 建立一個層
    project2 = lambda(()
    prog((counter my_layer)
        counter = 0
        axlVisibleDesign(nil)
        foreach(poly poly_list
            counter++
            my_layer = sprintf(nil "%s/KIMBOSS_%n",my_class,counter)
            axlLayerCreateNonConductor(my_layer)
            axlDBCreateShape(poly t my_layer nil nil)
            axlVisibleLayer(my_layer t)
            axlVisibleUpdate(t)
        )
    ))

    funcall(project1)
    
))

procedure(kimboss_Clear_Subclass()
prog((PCB_LAYER ST_LAYER my_class my_keyword select_dbid)
    PCB_LAYER   = "BOARD GEOMETRY"
    ST_LAYER    = "SUBSTRATE GEOMETRY"
    my_class    = nil
    my_keyword  = upperCase(sprintf(nil ".*%s.*",g_kimboss_key))
    cond(
        (axlDesignType(t) == "BOARD"    , my_class = PCB_LAYER)
        (axlDesignType(t) == "MCM"      , my_class = ST_LAYER)
    )  
    axlSetFindFilter(?enabled '("noall" "shapes") ?onButtons '("all"))

    foreach(layer_name axlSubclasses(my_class)
        if(rexMatchp(my_keyword upperCase(layer_name)) then
            axlVisibleDesign(nil)
            axlVisibleLayer(sprintf(nil "%s/%s",my_class,layer_name) t)
            axlVisibleUpdate(t)
            axlClearSelSet()
            axlAddSelectAll()
            select_dbid = axlGetSelSet()
            axlClearSelSet()
            axlDBCloak('axlDeleteObject(select_dbid) '(shape disableDisplay))
            axlDeleteByLayer(layer_name)
            axlDeleteObject(axlLayerGet(sprintf(nil "%s/%s",my_class,layer_name)))
        )
    )
))

procedure(kimboss_Create_Polygon()
prog((r_path1,poly1,r_path2,poly2)
    r_path1 = axlPathStart(list(list(-10,-10)))
    axlPathLine(r_path1,0,list(-110,-10))
    axlPathLine(r_path1,0,list(-110,-110))
    axlPathLine(r_path1,0,list(-10,-110))
    axlPathLine(r_path1,0,list(-10,-10))
    poly1   = axlPolyFromDB(r_path1) 

    r_path2 = axlPathStart(list(list(10,10)))
    axlPathLine(r_path2,0,list(110,10))
    axlPathLine(r_path2,0,list(110,110))
    axlPathLine(r_path2,0,list(10,110))
    axlPathLine(r_path2,0,list(10,10))
    poly2   = axlPolyFromDB(r_path2) 

    g_kimboss_polylist = append(poly1,poly2)
))

kimboss_Create_Polygon()
kimboss_Draw_Polygon(?poly g_kimboss_polylist)