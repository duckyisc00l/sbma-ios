class UWB_GoodSky_Menu_C : public UUserWidget
{
public:
    class UWidgetTree* WidgetTree = "WidgetTree'spongebobs_meth/Content/GoodSky/Source/UI/WB_GoodSky_Menu.WB_GoodSky_Menu_C:WidgetTree'";
    bool bAllowTemplate = true;
    bool bValidTemplate = true;
    FSoftObjectPath TemplateAsset = FSoftObjectPath("/Game/GoodSky/Source/UI/WB_GoodSky_Menu.WidgetArchetype");
    TArray<unknown> DynamicBindingObjects = {};
    class UFunction* UberGraphFunction = "Function'spongebobs_meth/Content/GoodSky/Source/UI/WB_GoodSky_Menu.WB_GoodSky_Menu_C:ExecuteUbergraph_WB_GoodSky_Menu'";
    struct FPointerToUberGraphFrame UberGraphFrame = {};
    bool bHasScriptImplementedTick = false;
    bool bHasScriptImplementedPaint = false;
    class UImage* background_01;
    class UImage* background_02;
    class UButton* Button_110;
    class UComboBoxString* ComboBoxString_0;
    class UComboBoxString* ComboBoxString_1;
    class UComboBoxString* ComboBoxString_Pedestal;
    class UComboBoxString* SkyPreset_ComboBoxString;
    class USlider* Slider_CameraPitch;
    class USlider* Slider_TurnSpeedRate;
    class USlider* Slider_TurnTable;
    TMulticastInlineDelegate<void(float NewParam)> Camera_Rotate;
    TMulticastInlineDelegate<void(FString NewParam)> GoodSky_Style Clouds;
    TMulticastInlineDelegate<void(float NewParam)> changeMat;
    TMulticastInlineDelegate<void(float NewParam)> Camera_ChangeRotateSpeed;
    TMulticastInlineDelegate<void(float NewParam)> Camera_Pitch;
    TMulticastInlineDelegate<void(float NewParam)> Surface Rough Intensity;
    TMulticastInlineDelegate<void(float NewParam)> AO Intensity;
    TMulticastInlineDelegate<void(FString NewParam)> Statues;
    TMulticastInlineDelegate<void(FString NewParam)> Sky Preset;
    TMulticastInlineDelegate<void(FString NewParam)> GoodSky_MeshType;
    TMulticastInlineDelegate<void(FString NewParam)> GoodSky_Clouds_Coverage;
    TMulticastInlineDelegate<void()> GoodSky_Randomize;

};