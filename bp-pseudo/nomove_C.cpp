class Unomove_C : public UCharacter
{
public:
    TArray<unknown> DynamicBindingObjects = {};
    class USimpleConstructionScript* SimpleConstructionScript = "SimpleConstructionScript'spongebobs_meth/Content/npcs/fish_h/normal/nomove.nomove_C:SimpleConstructionScript_0'";
    class UFunction* UberGraphFunction = "Function'spongebobs_meth/Content/npcs/fish_h/normal/nomove.nomove_C:ExecuteUbergraph_nomove'";
    struct FPointerToUberGraphFrame UberGraphFrame = {};
    float BaseTurnRate = 45;
    float BaseLookUpRate = 45;
    int32 Health = 25;
    int32 Damage = 25;
    class USkeletalMeshComponent* Mesh = "SkeletalMeshComponent'spongebobs_meth/Content/npcs/fish_h/normal/nomove.Default__nomove_C:CharacterMesh0'";
    class UCharacterMovementComponent* CharacterMovement = "CharacterMovementComponent'spongebobs_meth/Content/npcs/fish_h/normal/nomove.Default__nomove_C:CharMoveComp'";
    class UCapsuleComponent* CapsuleComponent = "CapsuleComponent'spongebobs_meth/Content/npcs/fish_h/normal/nomove.Default__nomove_C:CollisionCylinder'";
    bool bUseControllerRotationYaw = false;
    class UCapsuleComponent* RootComponent = "CapsuleComponent'spongebobs_meth/Content/npcs/fish_h/normal/nomove.Default__nomove_C:CollisionCylinder'";
    class USpringArmComponent* CameraBoom;
    bool IsMoving?;

};