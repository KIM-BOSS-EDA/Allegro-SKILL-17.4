g_kimboss_ModName   = "Check_Drill_Within_Outline"

procedure(kimboss_main()
prog((re_status)
    re_status = axlOKToProceed()
    if(not(re_status) then
        axlUIConfirm(sprintf(nil "<<--- warning ---->>\n\n Please Finish Current Command First."))
    )
    
    meassage = errset(
        progn(
            kimboss_declare()
            g_kimboss_BoardArea = kimboss_GetBoardArea()
            kimboss_GetDrillPoly()
            kimboss_CheckDillinBoard()
            kimboss_ExportReport()
        )
    t)
    
    unless(meassage
        axlUIConfirm(sprintf(nil "%s : \n\n%s",g_kimboss_ModName, caar(last(errset.errset))) 'error)    
    )
))

procedure(kimboss_declare()
prog(()
    defstruct(MyDrill xy name type)
    g_kimboss_BoardArea     = nil       ;list 狀態
    g_kimboss_DrillPoly     = makeTable("" nil)
    g_kimboss_ErrorData     = makeTable("" nil)
    g_kimboss_ErrorCounter  = 0
))

procedure(kimboss_GetBoardArea()
prog((PCB_LAYER,ST_LAYER,outline,get_outline,T_0001,T_0001,Poly_0001,Poly_0002)
    ; ------------------------------->>【 初始化變數 】
    PCB_LAYER   = "BOARD GEOMETRY/OUTLINE"
    ST_LAYER    = "SUBSTRATE GEOMETRY/OUTLINE"
    outline     = nil
    T_0001      = nil   ; 收集XXX線寬的層 Table格式 ( 可自訂 )
    T_0002      = nil   ; 收集XXX線寬的層 Table格式 ( 可自訂 )
    Poly_0001   = nil   ; 收集XXX線寬的層 Table格式 ( 可自訂 )
    Poly_0002   = nil   ; 收集XXX線寬的層 Table格式 ( 可自訂 )
    ; ------------------------------->>【 抓取版框的 dbid 】
    get_outline = lambda((@key (width nil))
        prog((Table select_dbid start_point end_point)
            if(not(width) then error("Please specify the width of the outline layer to be retrieved."))
            Table   =   makeTable("" nil)
            axlVisibleDesign(nil)
            axlVisibleLayer(outline, t)
            axlSetFindFilter(?enabled '("noall" "LINESEGS") ?onButtons '("all"))
            axlVisibleUpdate(t)
            axlClearSelSet()
            axlAddSelectAll()
            select_dbid = nil
            select_dbid = axlGetSelSet()
            foreach(seg select_dbid
                if(seg->width && seg->width == width then
                    ; ( (x1,y1) , (x2,y2) ) 第一個是  startPoint、第二個是endPoint
                    start_point         = car(linereadstring(sprintf(nil "%L" car(seg->startEnd))))
                    end_point           = car(linereadstring(sprintf(nil "%L" cadr(seg->startEnd))))
                    Table[start_point]  = cons(seg Table[start_point]) 
                    Table[end_point]    = cons(seg Table[end_point]) 
                )    
            )

            if(length(Table) > 0 then
                return(Table)
            )
        )    
    )
    ; ------------------------------->>【 建立版框的Polygon 】
    get_boardpoly = lambda((@key (table nil))
        prog((my_polylist,first_bool,first_point,my_path,my_point,start_db,p_start_xy,p_end_xy,p_isClockwise,p_width,p_center,isClockwise)
            if(not(table) then error("No segment table input"))
                ; 先找到起始點位(必須是->startEnd 的car)
                my_polylist = nil
                Teleport1
                first_bool  = t     ; 代表這是第一次的線段
                first_point = nil   ; 第一個點
                my_path     = nil   ; 重製R_path
                my_point    = nil   ; 當前Table key
                start_db    = prog((start_xy)
                    foreach(xy table
                        foreach(dbid table[xy]
                            start_xy = car(linereadstring(sprintf(nil "%L" car(dbid->startEnd)))) 
                            ; printf("dbid | %A\n",start_xy)      ; 驗證確實有return出去用的
                            if(start_xy == xy then
                                my_point    = start_xy
                                first_point = start_xy
                                return(dbid)    
                            )
                        )
                    )
                )

                Teleport2   ;下一個線段的起始點
                p_start_xy      =   car(linereadstring(sprintf(nil "%L" car(start_db->startEnd))))
                p_end_xy        =   car(linereadstring(sprintf(nil "%L" cadr(start_db->startEnd))))
                p_isClockwise   =   start_db->isClockwise
                p_width         =   start_db->width
                p_center        =   start_db->xy

                cond(       ; 需要擔心arc startend 相反問題，可以理解成自動轉向
                    (p_start_xy ==  my_point,
                        p_start_xy  =   car(linereadstring(sprintf(nil "%L" car(start_db->startEnd))))
                        p_end_xy    =   car(linereadstring(sprintf(nil "%L" cadr(start_db->startEnd))))
                    )
                    (p_end_xy   ==  my_point,
                        p_start_xy  =   car(linereadstring(sprintf(nil "%L" cadr(start_db->startEnd))))
                        p_end_xy    =   car(linereadstring(sprintf(nil "%L" car(start_db->startEnd))))
                        isClockwise =   not(start_db->isClockwise)
                    )
                )
                printf("%A | %L -> %L\n",start_db->objType,p_start_xy,p_end_xy) ; 用於驗證的
                
                if(first_bool then
                    my_path     = axlPathStart(list(my_point))
                    first_bool  = nil
                )

                cond(
                    (lowerCase(start_db->objType) == "line",
                        axlPathLine(my_path,p_width,p_end_xy)
                    )
                    (lowerCase(start_db->objType) == "arc",
                        axlPathArcCenter(my_path,p_width,p_end_xy,p_isClockwise,p_center)
                    )
                )
                
                
                ; 檢查重複的dbid線段。
                table[my_point] = remove(start_db table[my_point])
                cond(
                    (table[p_end_xy] && length(table[p_end_xy]) == 2,
                        if(length(table[my_point]) == 0 then
                            remove(my_point table)
                        )
                        
                        table[p_end_xy]     = remove(start_db table[p_end_xy])
                        start_db            = car(table[p_end_xy])
                        my_point            = p_end_xy
                        go( Teleport2 )
                    )
                    (p_end_xy == first_point && length(table[my_point]) == 0,
                        remove(my_point     table)
                        remove(first_point  table)
                        my_polylist = append(axlPolyFromDB(my_path) my_polylist)
                    )
                    (length(table[p_end_xy]) == 1,
                        error(sprintf(nil "%L not close",p_end_xy))
                    )
                    (t,
                        error(sprintf(nil "%L have stack segments",my_point))
                    )
                )

                if(length(table)>0 then
                    printf("------->> Next board outline create\n")
                    go( Teleport1 )
                else
                    return(my_polylist)
                )
        )
    )
    
    ; ------------------------------->>【 功能開始 】 
    cond(
        (axlDesignType(t) == "BOARD"    , outline = PCB_LAYER)
        (axlDesignType(t) == "MCM"      , outline = ST_LAYER)
    )

    T_0001          = funcall(get_outline ?width 0.0)
    T_0002          = funcall(get_outline ?width 0.0)

    if(T_0001 then
        Poly_0001   = funcall(get_boardpoly ?table T_0001)
    )
    if(T_0002 then
        Poly_0002   = funcall(get_boardpoly ?table T_0002)
    )
    
    ; ------------------------------->>【 Poly 的合併或是消除 】
    ;       :D
    ;       :D
    ;       :D
    ;       :D
    ;       :D
    ;       :D
    ;       :D
    ;       :D
    ; ------------------------------->>【 回傳Polygon 】
    return(Poly_0001)
))

procedure(kimboss_GetDrillPoly()
let((select_dbid,counter)
    axlVisibleDesign(nil)
    axlVisibleLayer("VIA CLASS" t)
    axlVisibleLayer("PIN" t)
    axlSetFindFilter(?enabled '("noall" "VIAS" "PINS") ?onButtons '("all"))
    axlVisibleUpdate(t)
    axlClearSelSet()
    axlAddSelectAll()
    select_dbid = nil
    select_dbid = axlGetSelSet()
    axlClearSelSet()
    counter     = 0
    if(select_dbid then
        foreach(via select_dbid
            counter++
            g_kimboss_DrillPoly[counter] = make_MyDrill(
                                                ?xy     via->xy 
                                                ?name   via->name
                                                ?type   via->objType
                                            )
        )
    ) 
))

procedure(kimboss_CheckDillinBoard()
let((data via_xy via_name via_objtype in_board)
    if(length(g_kimboss_DrillPoly) > 0 then
        foreach(num g_kimboss_DrillPoly->?
            data            =   g_kimboss_DrillPoly[num]
            via_xy          =   data->xy
            via_name        =   data->name
            via_objtype     =   data->type
            in_board        =   nil
            foreach(poly g_kimboss_BoardArea
                if(axlGeoPointInShape(via_xy poly) then
                    in_board = t
                )
            )

            if(not(in_board) then
                kimboss_AddErrorInfo(?xy via_xy,?type via_objtype,?padstack via_name)
            )
            
        )
    )
))

procedure(kimboss_AddErrorInfo(@key (xy nil) (type nil) (padstack nil))
let((data)
    g_kimboss_ErrorCounter++
    data    = declare(arrayp[3])
    data[0] = xy
    data[1] = type
    data[2] = padstack
    g_kimboss_ErrorData[g_kimboss_ErrorCounter] = data
))

procedure(kimboss_ExportReport()
let((design_path report_file Auto_str output data my_str error_count temp_str)
    design_path     = getWorkingDir()
    report_file     = sprintf(nil "%s/%s.txt",design_path,g_kimboss_ModName)

    Auto_str        = lambda((in_value)
    prog((my_str)
        my_str = nil
        cond(
            (stringp(in_value)      ,my_str = in_value)
            (listp(in_value)        ,my_str = sprintf(nil "%L",in_value))
            (floatp(in_value)       ,my_str = sprintf(nil "%f",in_value))
            (integerp(in_value)     ,my_str = sprintf(nil "%n",in_value))
            (t                      ,my_str = "nil")
        )
        return(my_str)
    ))
    
    output          = outfile(report_file "w")
    if(length(g_kimboss_ErrorData->?)>0 then
        foreach(name g_kimboss_ErrorData->?
            data        =   g_kimboss_ErrorData[name]
            my_str      =   ""
            error_count =   length(data)
            for(num 0 error_count-1
                temp_str    =   funcall(Auto_str data[num])
                if(not(num == error_count-1) then 
                    my_str = strcat(my_str temp_str "|")
                else
                    my_str = strcat(my_str temp_str "\n")
                )    
            )
            fprintf(output ,my_str)
        )
    else
        fprintf(output ,"No Error Find\n")
    )

    close(output)
))