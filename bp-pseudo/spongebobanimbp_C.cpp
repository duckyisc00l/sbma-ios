class Uspongebobanimbp_C : public UAnimInstance
{
public:
    TArray<struct FBakedAnimationStateMachine> BakedStateMachines = {
        {
            "MachineName": FName("New State Machine"),
            "InitialState": 0,
            "States": {
                {
                    "StateName": FName("idle_run"),
                    "Transitions": {
                        {
                            "CanTakeDelegateIndex": 9,
                            "CustomResultNodeIndex": -1,
                            "TransitionIndex": 0,
                            "bDesiredTransitionReturnValue": true,
                            "bAutomaticRemainingTimeRule": false,
                            "PoseEvaluatorLinks": {}
                        }
                    },
                    "StateRootNodeIndex": 1,
                    "StartNotify": -1,
                    "EndNotify": -1,
                    "FullyBlendedNotify": -1,
                    "bIsAConduit": false,
                    "EntryRuleNodeIndex": -1,
                    "PlayerNodeIndices": {},
                    "LayerNodeIndices": {},
                    "bAlwaysResetOnEntry": false
                },
                {
                    "StateName": FName("s_Jumping_Up"),
                    "Transitions": {
                        {
                            "CanTakeDelegateIndex": 10,
                            "CustomResultNodeIndex": -1,
                            "TransitionIndex": 1,
                            "bDesiredTransitionReturnValue": true,
                            "bAutomaticRemainingTimeRule": false,
                            "PoseEvaluatorLinks": {}
                        }
                    },
                    "StateRootNodeIndex": 3,
                    "StartNotify": -1,
                    "EndNotify": -1,
                    "FullyBlendedNotify": -1,
                    "bIsAConduit": false,
                    "EntryRuleNodeIndex": -1,
                    "PlayerNodeIndices": {},
                    "LayerNodeIndices": {},
                    "bAlwaysResetOnEntry": false
                },
                {
                    "StateName": FName("s_Fall_A_Loop"),
                    "Transitions": {
                        {
                            "CanTakeDelegateIndex": 11,
                            "CustomResultNodeIndex": -1,
                            "TransitionIndex": 2,
                            "bDesiredTransitionReturnValue": true,
                            "bAutomaticRemainingTimeRule": false,
                            "PoseEvaluatorLinks": {}
                        }
                    },
                    "StateRootNodeIndex": 5,
                    "StartNotify": -1,
                    "EndNotify": -1,
                    "FullyBlendedNotify": -1,
                    "bIsAConduit": false,
                    "EntryRuleNodeIndex": -1,
                    "PlayerNodeIndices": {},
                    "LayerNodeIndices": {},
                    "bAlwaysResetOnEntry": false
                },
                {
                    "StateName": FName("s_Jumping_Down"),
                    "Transitions": {
                        {
                            "CanTakeDelegateIndex": 12,
                            "CustomResultNodeIndex": -1,
                            "TransitionIndex": 3,
                            "bDesiredTransitionReturnValue": true,
                            "bAutomaticRemainingTimeRule": false,
                            "PoseEvaluatorLinks": {}
                        }
                    },
                    "StateRootNodeIndex": 7,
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
            "Transitions": {
                {
                    "PreviousState": 0,
                    "NextState": 1,
                    "CrossfadeDuration": 0.2,
                    "StartNotify": -1,
                    "EndNotify": -1,
                    "InterruptNotify": -1,
                    "BlendMode": EAlphaBlendOption::HermiteCubic,
                    "CustomCurve": nullptr,
                    "BlendProfile": nullptr,
                    "LogicType": ETransitionLogicType::TLT_StandardBlend,
                    "StateName": FName("None")
                },
                {
                    "PreviousState": 1,
                    "NextState": 2,
                    "CrossfadeDuration": 0.2,
                    "StartNotify": -1,
                    "EndNotify": -1,
                    "InterruptNotify": -1,
                    "BlendMode": EAlphaBlendOption::HermiteCubic,
                    "CustomCurve": nullptr,
                    "BlendProfile": nullptr,
                    "LogicType": ETransitionLogicType::TLT_StandardBlend,
                    "StateName": FName("None")
                },
                {
                    "PreviousState": 2,
                    "NextState": 3,
                    "CrossfadeDuration": 0.2,
                    "StartNotify": -1,
                    "EndNotify": -1,
                    "InterruptNotify": -1,
                    "BlendMode": EAlphaBlendOption::HermiteCubic,
                    "CustomCurve": nullptr,
                    "BlendProfile": nullptr,
                    "LogicType": ETransitionLogicType::TLT_StandardBlend,
                    "StateName": FName("None")
                },
                {
                    "PreviousState": 3,
                    "NextState": 0,
                    "CrossfadeDuration": 0.2,
                    "StartNotify": -1,
                    "EndNotify": -1,
                    "InterruptNotify": -1,
                    "BlendMode": EAlphaBlendOption::HermiteCubic,
                    "CustomCurve": nullptr,
                    "BlendProfile": nullptr,
                    "LogicType": ETransitionLogicType::TLT_StandardBlend,
                    "StateName": FName("None")
                }
            }
        }
    };
    class USkeleton* TargetSkeleton = "Skeleton'spongebobs_meth/Content/anims/spongebob/spongebob_drunk_bind_Skeleton.spongebob_drunk_bind_Skeleton'";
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
        },
        {
            "BoundFunction": FName("None"),
            "CopyRecords": {
                {
                    "SourcePropertyName": FName("isinair"),
                    "SourceSubPropertyName": FName("None"),
                    "SourceArrayIndex": 0,
                    "bInstanceIsTarget": false,
                    "PostCopyOperation": EPostCopyOperation::None,
                    "DestProperty": bCanEnterTransition,
                    "DestArrayIndex": 0,
                    "Size": 1,
                    "CachedSourceProperty": isinair,
                    "CachedSourceStructSubProperty": nullptr
                }
            },
            "Function": nullptr,
            "ValueHandlerNodeProperty": AnimGraphNode_TransitionResult
        },
        {
            "BoundFunction": FName("EvaluateGraphExposedInputs_ExecuteUbergraph_spongebobanimbp_AnimGraphNode_TransitionResult_273B1F72442E35CF2260F380BD569CA8"),
            "CopyRecords": {},
            "Function": "Function'spongebobs_meth/Content/anims/spongebob/spongebobanimbp.spongebobanimbp_C:EvaluateGraphExposedInputs_ExecuteUbergraph_spongebobanimbp_AnimGraphNode_TransitionResult_273B1F72442E35CF2260F380BD569CA8'",
            "ValueHandlerNodeProperty": AnimGraphNode_TransitionResult_1
        },
        {
            "BoundFunction": FName("None"),
            "CopyRecords": {
                {
                    "SourcePropertyName": FName("isinair"),
                    "SourceSubPropertyName": FName("None"),
                    "SourceArrayIndex": 0,
                    "bInstanceIsTarget": false,
                    "PostCopyOperation": EPostCopyOperation::LogicalNegateBool,
                    "DestProperty": bCanEnterTransition,
                    "DestArrayIndex": 0,
                    "Size": 1,
                    "CachedSourceProperty": isinair,
                    "CachedSourceStructSubProperty": nullptr
                }
            },
            "Function": nullptr,
            "ValueHandlerNodeProperty": AnimGraphNode_TransitionResult_2
        },
        {
            "BoundFunction": FName("EvaluateGraphExposedInputs_ExecuteUbergraph_spongebobanimbp_AnimGraphNode_TransitionResult_B41B66784A3E21006925C19790C84235"),
            "CopyRecords": {},
            "Function": "Function'spongebobs_meth/Content/anims/spongebob/spongebobanimbp.spongebobanimbp_C:EvaluateGraphExposedInputs_ExecuteUbergraph_spongebobanimbp_AnimGraphNode_TransitionResult_B41B66784A3E21006925C19790C84235'",
            "ValueHandlerNodeProperty": AnimGraphNode_TransitionResult_3
        }
    };
    class UFunction* UberGraphFunction = "Function'spongebobs_meth/Content/anims/spongebob/spongebobanimbp.spongebobanimbp_C:ExecuteUbergraph_spongebobanimbp'";
    struct FPointerToUberGraphFrame UberGraphFrame = {};
    struct FAnimNode_Root AnimGraphNode_Root = {
        "Result": {
            "LinkID": 13
        },
        "Name": FName("AnimGraph"),
        "Group": FName("None")
    };
    struct FAnimNode_TransitionResult AnimGraphNode_TransitionResult_3 = {
        "bCanEnterTransition": false
    };
    struct FAnimNode_TransitionResult AnimGraphNode_TransitionResult_2 = {
        "bCanEnterTransition": false
    };
    struct FAnimNode_TransitionResult AnimGraphNode_TransitionResult_1 = {
        "bCanEnterTransition": false
    };
    struct FAnimNode_TransitionResult AnimGraphNode_TransitionResult = {
        "bCanEnterTransition": false
    };
    struct FAnimNode_SequencePlayer AnimGraphNode_SequencePlayer_2 = {
        "Sequence": "AnimSequence'spongebobs_meth/Content/anims/spongebob/s_Jumping_Down.s_Jumping_Down'",
        "PlayRateBasis": 1,
        "PlayRate": 1,
        "PlayRateScaleBiasClamp": {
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
        },
        "StartPosition": 0,
        "bLoopAnimation": true,
        "GroupIndex": -1,
        "GroupRole": EAnimGroupRole::CanBeLeader,
        "bIgnoreForRelevancyTest": false,
        "BlendWeight": 0,
        "InternalTimeAccumulator": 0
    };
    struct FAnimNode_StateResult AnimGraphNode_StateResult_3 = {
        "Result": {
            "LinkID": 5
        },
        "Name": FName("s_Jumping_Down"),
        "Group": FName("None")
    };
    struct FAnimNode_SequencePlayer AnimGraphNode_SequencePlayer_1 = {
        "Sequence": "AnimSequence'spongebobs_meth/Content/anims/spongebob/s_Fall_A_Loop.s_Fall_A_Loop'",
        "PlayRateBasis": 1,
        "PlayRate": 1,
        "PlayRateScaleBiasClamp": {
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
        },
        "StartPosition": 0,
        "bLoopAnimation": true,
        "GroupIndex": -1,
        "GroupRole": EAnimGroupRole::CanBeLeader,
        "bIgnoreForRelevancyTest": false,
        "BlendWeight": 0,
        "InternalTimeAccumulator": 0
    };
    struct FAnimNode_StateResult AnimGraphNode_StateResult_2 = {
        "Result": {
            "LinkID": 7
        },
        "Name": FName("s_Fall_A_Loop"),
        "Group": FName("None")
    };
    struct FAnimNode_SequencePlayer AnimGraphNode_SequencePlayer = {
        "Sequence": "AnimSequence'spongebobs_meth/Content/anims/spongebob/s_Jumping_Up.s_Jumping_Up'",
        "PlayRateBasis": 1,
        "PlayRate": 1,
        "PlayRateScaleBiasClamp": {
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
        },
        "StartPosition": 0,
        "bLoopAnimation": true,
        "GroupIndex": -1,
        "GroupRole": EAnimGroupRole::CanBeLeader,
        "bIgnoreForRelevancyTest": false,
        "BlendWeight": 0,
        "InternalTimeAccumulator": 0
    };
    struct FAnimNode_StateResult AnimGraphNode_StateResult_1 = {
        "Result": {
            "LinkID": 9
        },
        "Name": FName("s_Jumping_Up"),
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
        "BlendSpace": "BlendSpace1D'spongebobs_meth/Content/anims/spongebob/idle_run.idle_run'",
        "PreviousBlendSpace": nullptr,
        "GroupIndex": -1,
        "GroupRole": EAnimGroupRole::CanBeLeader,
        "bIgnoreForRelevancyTest": false,
        "BlendWeight": 0,
        "InternalTimeAccumulator": 0
    };
    struct FAnimNode_StateResult AnimGraphNode_StateResult = {
        "Result": {
            "LinkID": 11
        },
        "Name": FName("idle_run"),
        "Group": FName("None")
    };
    struct FAnimNode_StateMachine AnimGraphNode_StateMachine = {
        "StateMachineIndexInClass": 0,
        "MaxTransitionsPerFrame": 3,
        "bSkipFirstUpdateTransition": true,
        "bReinitializeOnBecomingRelevant": true
    };
    float speed;
    bool isinair;

};