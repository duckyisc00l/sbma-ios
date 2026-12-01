class USedan_C : public UWheeledVehicle
{
public:
    TArray<unknown> DynamicBindingObjects = {};
    class USimpleConstructionScript* SimpleConstructionScript = "SimpleConstructionScript'spongebobs_meth/Content/VehicleBP/Sedan/Sedan.Sedan_C:SimpleConstructionScript_2'";
    class UFunction* UberGraphFunction = "Function'spongebobs_meth/Content/VehicleBP/Sedan/Sedan.Sedan_C:ExecuteUbergraph_Sedan'";
    struct FPointerToUberGraphFrame UberGraphFrame = {};
    struct FLinearColor GearDisplayColor = FLinearColor(1, 1, 1, 1);
    struct FLinearColor GearDisplayReverseColor = FLinearColor(1, 0, 0, 1);
    class USkeletalMeshComponent* Mesh = "SkeletalMeshComponent'spongebobs_meth/Content/VehicleBP/Sedan/Sedan.Default__Sedan_C:VehicleMesh'";
    class UWheeledVehicleMovementComponent4W* VehicleMovement = "WheeledVehicleMovementComponent4W'spongebobs_meth/Content/VehicleBP/Sedan/Sedan.Default__Sedan_C:MovementComp'";
    float BaseEyeHeight = 0;
    class USkeletalMeshComponent* RootComponent = "SkeletalMeshComponent'spongebobs_meth/Content/VehicleBP/Sedan/Sedan.Default__Sedan_C:VehicleMesh'";
    class USkeletalMeshComponent* SkeletalMesh;
    class UStaticMeshComponent* boat_DrawCall_0;
    class UBoxComponent* Box;
    class UCameraComponent* InternalCamera;
    class USceneComponent* Scene;
    class UCameraComponent* ChaseCamera;
    class USpringArmComponent* SpringArm;
    bool IsInCar;
    bool InReverseGear;
    FString Speed Display String;
    FString Gear Display String;
    bool IsOverLapped?;

};