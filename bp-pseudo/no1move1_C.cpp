class Uno1move1_C : public UCharacter
{
public:
    TArray<unknown> DynamicBindingObjects = {};
    class USimpleConstructionScript* SimpleConstructionScript = "SimpleConstructionScript'spongebobs_meth/Content/npcs/fish_h/snow/no1move1.no1move1_C:SimpleConstructionScript_0'";
    class UFunction* UberGraphFunction = "Function'spongebobs_meth/Content/npcs/fish_h/snow/no1move1.no1move1_C:ExecuteUbergraph_no1move1'";
    struct FPointerToUberGraphFrame UberGraphFrame = {};
    float BaseTurnRate = 45;
    float BaseLookUpRate = 45;
    int32 Health = 25;
    int32 Damage = 25;
    class USkeletalMeshComponent* Mesh = "SkeletalMeshComponent'spongebobs_meth/Content/npcs/fish_h/snow/no1move1.Default__no1move1_C:CharacterMesh0'";
    class UCharacterMovementComponent* CharacterMovement = "CharacterMovementComponent'spongebobs_meth/Content/npcs/fish_h/snow/no1move1.Default__no1move1_C:CharMoveComp'";
    class UCapsuleComponent* CapsuleComponent = "CapsuleComponent'spongebobs_meth/Content/npcs/fish_h/snow/no1move1.Default__no1move1_C:CollisionCylinder'";
    bool bUseControllerRotationYaw = false;
    class UCapsuleComponent* RootComponent = "CapsuleComponent'spongebobs_meth/Content/npcs/fish_h/snow/no1move1.Default__no1move1_C:CollisionCylinder'";
    class USpringArmComponent* CameraBoom;
    bool IsMoving?;
    class UThirdPersonCharacter_C* Char REF;

};