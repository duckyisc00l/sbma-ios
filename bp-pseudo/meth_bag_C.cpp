class Ameth_bag_C : public AActor
{
public:
    TArray<unknown> DynamicBindingObjects = {};
    class USimpleConstructionScript* SimpleConstructionScript = "SimpleConstructionScript'spongebobs_meth/Content/models/meth_bag/meth_bag.meth_bag_C:SimpleConstructionScript_0'";
    class UFunction* UberGraphFunction = "Function'spongebobs_meth/Content/models/meth_bag/meth_bag.meth_bag_C:ExecuteUbergraph_meth_bag'";
    struct FPointerToUberGraphFrame UberGraphFrame = {};
    float Rotation_Speed = 30;
    struct FActorTickFunction PrimaryActorTick = {
        "bCanEverTick": true
    };
    class UBoxComponent* Box;
    class UStaticMeshComponent* StaticMesh;
    class USceneComponent* DefaultSceneRoot;

};