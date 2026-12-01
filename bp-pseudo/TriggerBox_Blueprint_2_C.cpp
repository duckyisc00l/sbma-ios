class UTriggerBox_Blueprint_2_C : public UTriggerBox
{
public:
    TArray<unknown> DynamicBindingObjects = {};
    class USimpleConstructionScript* SimpleConstructionScript = "SimpleConstructionScript'spongebobs_meth/Content/triggerboxes/TriggerBox_Blueprint_2.TriggerBox_Blueprint_2_C:SimpleConstructionScript_0'";
    class UFunction* UberGraphFunction = "Function'spongebobs_meth/Content/triggerboxes/TriggerBox_Blueprint_2.TriggerBox_Blueprint_2_C:ExecuteUbergraph_TriggerBox_Blueprint_2'";
    struct FPointerToUberGraphFrame UberGraphFrame = {};
    struct FTransform TeleportLocation = {
        "Rotation": FQuat(0, 0, 0, 1),
        "Translation": FVector(0, 0, 0),
        "Scale3D": FVector(1, 1, 1)
    };
    class UBoxComponent* CollisionComponent = "BoxComponent'spongebobs_meth/Content/triggerboxes/TriggerBox_Blueprint_2.Default__TriggerBox_Blueprint_2_C:CollisionComp'";
    class UBoxComponent* RootComponent = "BoxComponent'spongebobs_meth/Content/triggerboxes/TriggerBox_Blueprint_2.Default__TriggerBox_Blueprint_2_C:CollisionComp'";
    class UArrowComponent* Arrow;
    bool cantp?;

};