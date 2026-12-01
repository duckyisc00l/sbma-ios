class USedan_AnimBP_C : public UVehicleAnimInstance
{
public:
    class USkeleton* TargetSkeleton = "Skeleton'spongebobs_meth/Content/Vehicle/Sedan/Sedan_Skeleton.Sedan_Skeleton'";
    TMap<, > OrderedSavedPoseIndicesMap = {
    
    };
    class UFunction* UberGraphFunction = "Function'spongebobs_meth/Content/Vehicle/Sedan/Sedan_AnimBP.Sedan_AnimBP_C:ExecuteUbergraph_Sedan_AnimBP'";
    struct FPointerToUberGraphFrame UberGraphFrame = {};
    struct FAnimNode_Root AnimGraphNode_Root = {
        "Result": {
            "LinkID": 1
        },
        "Name": FName("AnimGraph"),
        "Group": FName("None")
    };
    struct FAnimNode_ConvertComponentToLocalSpace AnimGraphNode_ComponentToLocalSpace = {
        "ComponentPose": {
            "LinkID": 3
        }
    };
    struct FAnimNode_MeshSpaceRefPose AnimGraphNode_MeshRefPose = {};
    struct FAnimNode_WheelHandler AnimGraphNode_WheelHandler = {
        "ComponentPose": {
            "LinkID": 2
        },
        "LODThreshold": -1,
        "ActualAlpha": 0,
        "AlphaInputType": EAnimAlphaInputType::Float,
        "bAlphaBoolEnabled": true,
        "Alpha": 1,
        "AlphaScaleBias": {
            "Scale": 1,
            "Bias": 0
        },
        "AlphaBoolBlend": {
            "BlendInTime": 0,
            "BlendOutTime": 0,
            "BlendOption": EAlphaBlendOption::Linear,
            "bInitialized": false,
            "CustomCurve": nullptr,
            "AlphaBlend": {
                "CustomCurve": nullptr,
                "BlendTime": 0.2,
                "BlendOption": EAlphaBlendOption::Linear
            }
        },
        "AlphaCurveName": FName("None"),
        "AlphaScaleBiasClamp": {
            "bMapRange": false,
            "bClampResult": false,
            "bInterpResult": false,
            "InRange": {
                "Min": 0,
                "Max": 1
            },
            "OutRange": {
                "Min": 0,
                "Max": 1
            },
            "Scale": 1,
            "Bias": 0,
            "ClampMin": 0,
            "ClampMax": 1,
            "InterpSpeedIncreasing": 10,
            "InterpSpeedDecreasing": 10
        }
    };

};