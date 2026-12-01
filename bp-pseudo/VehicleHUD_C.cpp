class UVehicleHUD_C : public UHUD
{
public:
    class USimpleConstructionScript* SimpleConstructionScript = "SimpleConstructionScript'spongebobs_meth/Content/VehicleBP/Blueprints/VehicleHUD.VehicleHUD_C:SimpleConstructionScript_0'";
    class UFunction* UberGraphFunction = "Function'spongebobs_meth/Content/VehicleBP/Blueprints/VehicleHUD.VehicleHUD_C:ExecuteUbergraph_VehicleHUD'";
    struct FPointerToUberGraphFrame UberGraphFrame = {};
    class USceneComponent* DefaultSceneRoot;
    float HUDXRatio;
    float HUDYRatio;
    FString SpeedDisplay;
    FString GearDisplay;
    bool HudVisible;
    bool InReverse;

};