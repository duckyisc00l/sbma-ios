class Ufish_h_beach_C : public UCharacter
{
public:
    TArray<unknown> DynamicBindingObjects = {};
    class USimpleConstructionScript* SimpleConstructionScript = "SimpleConstructionScript'spongebobs_meth/Content/npcs/fish_h/snow/fish_h_beach.fish_h_beach_C:SimpleConstructionScript_0'";
    class UFunction* UberGraphFunction = "Function'spongebobs_meth/Content/npcs/fish_h/snow/fish_h_beach.fish_h_beach_C:ExecuteUbergraph_fish_h_beach'";
    struct FPointerToUberGraphFrame UberGraphFrame = {};
    float BaseTurnRate = 45;
    float BaseLookUpRate = 45;
    int32 Health = 100;
    int32 Damage = 25;
    class USkeletalMeshComponent* Mesh = "SkeletalMeshComponent'spongebobs_meth/Content/npcs/fish_h/snow/fish_h_beach.Default__fish_h_beach_C:CharacterMesh0'";
    class UCharacterMovementComponent* CharacterMovement = "CharacterMovementComponent'spongebobs_meth/Content/npcs/fish_h/snow/fish_h_beach.Default__fish_h_beach_C:CharMoveComp'";
    class UCapsuleComponent* CapsuleComponent = "CapsuleComponent'spongebobs_meth/Content/npcs/fish_h/snow/fish_h_beach.Default__fish_h_beach_C:CollisionCylinder'";
    bool bUseControllerRotationYaw = false;
    class UCapsuleComponent* RootComponent = "CapsuleComponent'spongebobs_meth/Content/npcs/fish_h/snow/fish_h_beach.Default__fish_h_beach_C:CollisionCylinder'";
    class USpringArmComponent* CameraBoom;
    bool IsMoving?;
    class UThirdPersonCharacter_C* Char REF;

};