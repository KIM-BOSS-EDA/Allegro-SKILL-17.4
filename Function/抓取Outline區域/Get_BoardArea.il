
; load "C:\\Users\\Kim Lai\\Documents\\Codex\\2026-12-26\\new-chat-2\\Allegro-17.4-SKILL\\Function\\抓取Outline區域\\Get_BoardArea.il"
; kimboss_GetBoardArea()


procedure(kimboss_GetBoardArea()
prog(()
    ; ------------------------------->> 初始化變數
    PCB_LAYER   = "BOARD GEOMETRY/OUTLINE"
    ST_LAYER    = "SUBSTRATE GEOMETRY/OUTLINE"
    outline     = nil
    T_5678      = nil   ; 收集5.678線寬的層 ( 可自訂 )
    T_5333      = nil   ; 收集5.333線寬的層 ( 可自訂 )
    ; ------------------------------->> 初始化變數
    cond(
        (axlDesignType(t) == "BOARD"    , outline = PCB_LAYER)
        (axlDesignType(t) == "MCM"      , outline = ST_LAYER)
    )
    
    get_outline = lambda((@key (width nil))
        prog(()
            if(not(width) then error("Please specify the width of the outline layer to be retrieved."))
            axlVisibleDesign(nil)
            axlVisibleLayer(outline, t)
            axlSetFindFilter(?enabled '("noall" "LINESEGS") ?onButtons '("all"))
            axlVisibleUpdate(t)
            axlClearSelSet()
            axlAddSelectAll()
            select_dbid = nil
            select_dbid = axlGetSelSet()
            error()
        )    
    )
    
    T_5678      = funcall(get_outline ?width 0.0)
    error()
    
))