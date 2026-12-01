class Uending_menu_C : public UUserWidget
{
public:
    class UWidgetTree* WidgetTree = "WidgetTree'spongebobs_meth/Content/UI/ending_menu.ending_menu_C:WidgetTree'";
    bool bAllowTemplate = true;
    bool bValidTemplate = true;
    FSoftObjectPath TemplateAsset = FSoftObjectPath("/Game/UI/ending_menu.WidgetArchetype");
    TArray<unknown> DynamicBindingObjects = {};
    class UFunction* UberGraphFunction = "Function'spongebobs_meth/Content/UI/ending_menu.ending_menu_C:ExecuteUbergraph_ending_menu'";
    struct FPointerToUberGraphFrame UberGraphFrame = {};
    bool bHasScriptImplementedTick = false;
    bool bHasScriptImplementedPaint = false;
    class UImage* Image_308;
    class UButton* KillMrkrabs;
    class UButton* killpatrick;
    class UButton* Killyourself;

};