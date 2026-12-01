class UUI_C : public UUserWidget
{
public:
    class UWidgetTree* WidgetTree = "WidgetTree'spongebobs_meth/Content/UI/UI.UI_C:WidgetTree'";
    bool bAllowTemplate = true;
    bool bValidTemplate = true;
    TArray<struct FDelegateRuntimeBinding> Bindings = {
        {
            "ObjectName": "TextBlock_168",
            "PropertyName": FName("Text"),
            "FunctionName": FName("GetText_0"),
            "SourcePath": {
                "Segments": {
                    {
                        "Name": FName("GetText_0"),
                        "ArrayIndex": -1
                    }
                },
                "CachedFunction": nullptr
            },
            "Kind": EBindingKind::Function
        },
        {
            "ObjectName": "number",
            "PropertyName": FName("Text"),
            "FunctionName": FName("GetText_0"),
            "SourcePath": {
                "Segments": {
                    {
                        "Name": FName("GetText_0"),
                        "ArrayIndex": -1
                    }
                },
                "CachedFunction": nullptr
            },
            "Kind": EBindingKind::Function
        },
        {
            "ObjectName": "number2",
            "PropertyName": FName("Text"),
            "FunctionName": FName("Get_number2_Text_0"),
            "SourcePath": {
                "Segments": {
                    {
                        "Name": FName("Get_number2_Text_0"),
                        "ArrayIndex": -1
                    }
                },
                "CachedFunction": nullptr
            },
            "Kind": EBindingKind::Function
        },
        {
            "ObjectName": "ProgressBar_70",
            "PropertyName": FName("Percent"),
            "FunctionName": FName("GetPercent_0"),
            "SourcePath": {
                "Segments": {
                    {
                        "Name": FName("GetPercent_0"),
                        "ArrayIndex": -1
                    }
                },
                "CachedFunction": nullptr
            },
            "Kind": EBindingKind::Function
        }
    };
    TArray<unknown> Animations = {};
    FSoftObjectPath TemplateAsset = FSoftObjectPath("/Game/UI/UI.WidgetArchetype");
    class UFunction* UberGraphFunction = "Function'spongebobs_meth/Content/UI/UI.UI_C:ExecuteUbergraph_UI'";
    struct FPointerToUberGraphFrame UberGraphFrame = {};
    bool bHasScriptImplementedPaint = false;
    class UWidgetAnimation* fade;
    class UTextBlock* +overduemethmoney;
    class UTextBlock* -overduemethmoney;
    class UTextBlock* 3;
    class UImage* box;
    class UImage* box10;
    class UImage* box2;
    class UImage* box3;
    class UImage* box4;
    class UImage* box5;
    class UImage* box6;
    class UImage* box7;
    class UImage* box8;
    class UImage* box9;
    class UImage* Image_68;
    class UImage* methbag;
    class UTextBlock* number;
    class UTextBlock* number2;
    class UTextBlock* objective1;
    class UTextBlock* objective10;
    class UTextBlock* objective11;
    class UTextBlock* objective2;
    class UTextBlock* objective3;
    class UTextBlock* objective4;
    class UTextBlock* objective5;
    class UTextBlock* objective6;
    class UTextBlock* objective7;
    class UTextBlock* objective8;
    class UTextBlock* objective9;
    class UTextBlock* outof5;
    class UProgressBar* ProgressBar_70;
    class UTextBlock* speech1;
    class UTextBlock* speech10;
    class UTextBlock* speech11;
    class UTextBlock* speech2;
    class UTextBlock* speech3;
    class UTextBlock* speech4;
    class UTextBlock* speech5;
    class UTextBlock* speech6;
    class UTextBlock* speech7;
    class UTextBlock* speech9;
private:
    class UTextBlock* TextBlock_168;

};