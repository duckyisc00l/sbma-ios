class Ufish_h_C : public UAnimInstance
{
public:
    TArray<struct FBakedAnimationStateMachine> BakedStateMachines = {
        {
            "MachineName": FName("New State Machine"),
            "InitialState": 0,
            "States": {
                {
                    "StateName": FName("fish_h_anim"),
                    "Transitions": {},
                    "StateRootNodeIndex": 1,
                    "StartNotify": -1,
                    "EndNotify": -1,
                    "FullyBlendedNotify": -1,
                    "bIsAConduit": false,
                    "EntryRuleNodeIndex": -1,
                    "PlayerNodeIndices": {},
                    "LayerNodeIndices": {},
                    "bAlwaysResetOnEntry": false
                }
            },
            "Transitions": {}
        }
    };
    class USkeleton* TargetSkeleton = "Skeleton'spongebobs_meth/Content/npcs/fish_h/beach/fish_h_beach_skel_Skeleton.fish_h_beach_skel_Skeleton'";
    TMap<, > OrderedSavedPoseIndicesMap = {
    
    };
    TArray<struct FExposedValueHandler> EvaluateGraphExposedInputs = {
        {
            "BoundFunction": FName("None"),
            "CopyRecords": {
                {
                    "SourcePropertyName": FName("speed"),
                    "SourceSubPropertyName": FName("None"),
                    "SourceArrayIndex": 0,
                    "bInstanceIsTarget": false,
                    "PostCopyOperation": EPostCopyOperation::None,
                    "DestProperty": X,
                    "DestArrayIndex": 0,
                    "Size": 4,
                    "CachedSourceProperty": speed,
                    "CachedSourceStructSubProperty": nullptr
                }
            },
            "Function": nullptr,
            "ValueHandlerNodeProperty": AnimGraphNode_BlendSpacePlayer
        }
    };
    class UFunction* UberGraphFunction = "Function'spongebobs_meth/Content/npcs/fish_h/beach/fish_h.fish_h_C:ExecuteUbergraph_fish_h'";
    struct FPointerToUberGraphFrame UberGraphFrame = {};
    struct FAnimNode_Root AnimGraphNode_Root = {
        "Result": {
            "LinkID": 3
        },
        "Name": FName("AnimGraph"),
        "Group": FName("None")
    };
    struct FAnimNode_BlendSpacePlayer AnimGraphNode_BlendSpacePlayer = {
        "X": 0,
        "Y": 0,
        "Z": 0,
        "PlayRate": 1,
        "bLoop": true,
        "bResetPlayTimeWhenBlendSpaceChanges": true,
        "StartPosition": 0,
        "BlendSpace": "BlendSpace1D'spongebobs_meth/Content/npcs/fish_h/beach/fish_h_anim.fish_h_anim'",
        "PreviousBlendSpace": nullptr,
        "GroupIndex": -1,
        "GroupRole": EAnimGroupRole::CanBeLeader,
        "bIgnoreForRelevancyTest": false,
        "BlendWeight": 0,
        "InternalTimeAccumulator": 0
    };
    struct FAnimNode_StateResult AnimGraphNode_StateResult = {
        "Result": {
            "LinkID": 1
        },
        "Name": FName("fish_h_anim"),
        "Group": FName("None")
    };
    struct FAnimNode_StateMachine AnimGraphNode_StateMachine = {
        "StateMachineIndexInClass": 0,
        "MaxTransitionsPerFrame": 3,
        "bSkipFirstUpdateTransition": true,
        "bReinitializeOnBecomingRelevant": true
    };
    bool Isinair;
    float speed;

};