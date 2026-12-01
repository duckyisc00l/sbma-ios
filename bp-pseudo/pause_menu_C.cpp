class Upause_menu_C : public UUserWidget
{
public:
    class UWidgetTree* WidgetTree = "WidgetTree'spongebobs_meth/Content/UI/pause_menu.pause_menu_C:WidgetTree'";
    bool bAllowTemplate = true;
    bool bValidTemplate = true;
    FSoftObjectPath TemplateAsset = FSoftObjectPath("/Game/UI/pause_menu.WidgetArchetype");
    TArray<unknown> DynamicBindingObjects = {};
    class UFunction* UberGraphFunction = "Function'spongebobs_meth/Content/UI/pause_menu.pause_menu_C:ExecuteUbergraph_pause_menu'";
    struct FPointerToUberGraphFrame UberGraphFrame = {};
    bool bHasScriptImplementedTick = false;
    bool bHasScriptImplementedPaint = false;
    class UButton* back;
    class UButton* back_1;
    class UButton* controls;
    class UTextBlock* controls_text;
    class UImage* Image_88;
    class UButton* mainmenu;
    class UButton* quit;

};