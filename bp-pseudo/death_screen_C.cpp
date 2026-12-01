class Udeath_screen_C : public UUserWidget
{
public:
    class UWidgetTree* WidgetTree = "WidgetTree'spongebobs_meth/Content/UI/death_screen.death_screen_C:WidgetTree'";
    bool bAllowTemplate = true;
    bool bValidTemplate = true;
    FSoftObjectPath TemplateAsset = FSoftObjectPath("/Game/UI/death_screen.WidgetArchetype");
    TArray<unknown> DynamicBindingObjects = {};
    class UFunction* UberGraphFunction = "Function'spongebobs_meth/Content/UI/death_screen.death_screen_C:ExecuteUbergraph_death_screen'";
    struct FPointerToUberGraphFrame UberGraphFrame = {};
    bool bHasScriptImplementedTick = false;
    bool bHasScriptImplementedPaint = false;
    class UButton* Button_79;
    class UImage* Image_40;

};