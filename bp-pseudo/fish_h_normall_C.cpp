class Ufish_h_normall_C : public UCharacter
{
public:
    TArray<unknown> DynamicBindingObjects = {};
    class USimpleConstructionScript* SimpleConstructionScript = "SimpleConstructionScript'spongebobs_meth/Content/npcs/fish_h/normal/fish_h_normall.fish_h_normall_C:SimpleConstructionScript_0'";
    class UFunction* UberGraphFunction = "Function'spongebobs_meth/Content/npcs/fish_h/normal/fish_h_normall.fish_h_normall_C:ExecuteUbergraph_fish_h_normall'";
    struct FPointerToUberGraphFrame UberGraphFrame = {};
    float BaseTurnRate = 45;
    float BaseLookUpRate = 45;
    int32 Health = 100;
    int32 Damage = 25;
    class USkeletalMeshComponent* Mesh = "SkeletalMeshComponent'spongebobs_meth/Content/npcs/fish_h/normal/fish_h_normall.Default__fish_h_normall_C:CharacterMesh0'";
    class UCharacterMovementComponent* CharacterMovement = "CharacterMovementComponent'spongebobs_meth/Content/npcs/fish_h/normal/fish_h_normall.Default__fish_h_normall_C:CharMoveComp'";
    class UCapsuleComponent* CapsuleComponent = "CapsuleComponent'spongebobs_meth/Content/npcs/fish_h/normal/fish_h_normall.Default__fish_h_normall_C:CollisionCylinder'";
    bool bUseControllerRotationYaw = false;
    class UCapsuleComponent* RootComponent = "CapsuleComponent'spongebobs_meth/Content/npcs/fish_h/normal/fish_h_normall.Default__fish_h_normall_C:CollisionCylinder'";
    class USpringArmComponent* CameraBoom;
    bool IsMoving?;

};