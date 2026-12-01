class Umain_menu_C : public UUserWidget
{
public:
    class UWidgetTree* WidgetTree = "WidgetTree'spongebobs_meth/Content/UI/main_menu.main_menu_C:WidgetTree'";
    bool bAllowTemplate = true;
    bool bValidTemplate = true;
    FSoftObjectPath TemplateAsset = FSoftObjectPath("/Game/UI/main_menu.WidgetArchetype");
    TArray<unknown> DynamicBindingObjects = {};
    class UFunction* UberGraphFunction = "Function'spongebobs_meth/Content/UI/main_menu.main_menu_C:ExecuteUbergraph_main_menu'";
    struct FPointerToUberGraphFrame UberGraphFrame = {};
    bool bHasScriptImplementedTick = false;
    bool bHasScriptImplementedPaint = false;
    class UButton* back;
    class UImage* Black;
    class UButton* Credits;
    class UTextBlock* credstext;
    class UButton* gab;
    class UButton* gman;
    class UButton* Play;
    class UButton* quit;
    class UButton* runnin;
    class UTextBlock* TextBlock_3;
    class UTextBlock* TextBlock_5;
    class UTextBlock* TextBlock_213;

};