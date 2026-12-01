class UThirdPerson_AnimBP_C : public UAnimInstance
{
public:
    TArray<struct FBakedAnimationStateMachine> BakedStateMachines = {
        {
            "MachineName": FName("Default"),
            "InitialState": 0,
            "States": {
                {
                    "StateName": FName("Idle/Run"),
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
                    "StateName": FName("JumpStart"),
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
                    "StateName": FName("JumpLoop"),
                    "Transitions": {
                        {
                            "CanTakeDelegateIndex": 11,
                            "CustomResultNodeIndex": -1,
                            "TransitionIndex": 3,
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
                    "StateName": FName("JumpEnd"),
                    "Transitions": {
                        {
                            "CanTakeDelegateIndex": 12,
                            "CustomResultNodeIndex": -1,
                            "TransitionIndex": 2,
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
                }
            }
        }
    };
    class USkeleton* TargetSkeleton = "Skeleton'spongebobs_meth/Content/Mannequin/Character/Mesh/UE4_Mannequin_Skeleton.UE4_Mannequin_Skeleton'";
    TMap<, > OrderedSavedPoseIndicesMap = {
    
    };
    TArray<struct FExposedValueHandler> EvaluateGraphExposedInputs = {
        {
            "BoundFunction": FName("None"),
            "CopyRecords": {
                {
                    "SourcePropertyName": FName("Speed"),
                    "SourceSubPropertyName": FName("None"),
                    "SourceArrayIndex": 0,
                    "bInstanceIsTarget": false,
                    "PostCopyOperation": EPostCopyOperation::None,
                    "DestProperty": X,
                    "DestArrayIndex": 0,
                    "Size": 4,
                    "CachedSourceProperty": Speed,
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
                    "SourcePropertyName": FName("IsInAir?"),
                    "SourceSubPropertyName": FName("None"),
                    "SourceArrayIndex": 0,
                    "bInstanceIsTarget": false,
                    "PostCopyOperation": EPostCopyOperation::None,
                    "DestProperty": bCanEnterTransition,
                    "DestArrayIndex": 0,
                    "Size": 1,
                    "CachedSourceProperty": IsInAir?,
                    "CachedSourceStructSubProperty": nullptr
                }
            },
            "Function": nullptr,
            "ValueHandlerNodeProperty": AnimGraphNode_TransitionResult
        },
        {
            "BoundFunction": FName("EvaluateGraphExposedInputs_ExecuteUbergraph_ThirdPerson_AnimBP_AnimGraphNode_TransitionResult_F867B5374C7EFB9ED9010FA7431019DF"),
            "CopyRecords": {},
            "Function": "Function'spongebobs_meth/Content/Mannequin/Animations/ThirdPerson_AnimBP.ThirdPerson_AnimBP_C:EvaluateGraphExposedInputs_ExecuteUbergraph_ThirdPerson_AnimBP_AnimGraphNode_TransitionResult_F867B5374C7EFB9ED9010FA7431019DF'",
            "ValueHandlerNodeProperty": AnimGraphNode_TransitionResult_1
        },
        {
            "BoundFunction": FName("None"),
            "CopyRecords": {
                {
                    "SourcePropertyName": FName("IsInAir?"),
                    "SourceSubPropertyName": FName("None"),
                    "SourceArrayIndex": 0,
                    "bInstanceIsTarget": false,
                    "PostCopyOperation": EPostCopyOperation::LogicalNegateBool,
                    "DestProperty": bCanEnterTransition,
                    "DestArrayIndex": 0,
                    "Size": 1,
                    "CachedSourceProperty": IsInAir?,
                    "CachedSourceStructSubProperty": nullptr
                }
            },
            "Function": nullptr,
            "ValueHandlerNodeProperty": AnimGraphNode_TransitionResult_2
        },
        {
            "BoundFunction": FName("EvaluateGraphExposedInputs_ExecuteUbergraph_ThirdPerson_AnimBP_AnimGraphNode_TransitionResult_175FFF54400CA0EC412B7083B0989D7E"),
            "CopyRecords": {},
            "Function": "Function'spongebobs_meth/Content/Mannequin/Animations/ThirdPerson_AnimBP.ThirdPerson_AnimBP_C:EvaluateGraphExposedInputs_ExecuteUbergraph_ThirdPerson_AnimBP_AnimGraphNode_TransitionResult_175FFF54400CA0EC412B7083B0989D7E'",
            "ValueHandlerNodeProperty": AnimGraphNode_TransitionResult_3
        }
    };
    class UFunction* UberGraphFunction = "Function'spongebobs_meth/Content/Mannequin/Animations/ThirdPerson_AnimBP.ThirdPerson_AnimBP_C:ExecuteUbergraph_ThirdPerson_AnimBP'";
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
        "Sequence": "AnimSequence'spongebobs_meth/Content/Mannequin/Animations/ThirdPerson_Jump.ThirdPerson_Jump'",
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
        "bLoopAnimation": false,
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
        "Name": FName("JumpEnd"),
        "Group": FName("None")
    };
    struct FAnimNode_SequencePlayer AnimGraphNode_SequencePlayer_1 = {
        "Sequence": "AnimSequence'spongebobs_meth/Content/Mannequin/Animations/ThirdPersonJump_Loop.ThirdPersonJump_Loop'",
        "PlayRateBasis": 1,
        "PlayRate": 0.75,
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
        "Name": FName("JumpLoop"),
        "Group": FName("None")
    };
    struct FAnimNode_SequencePlayer AnimGraphNode_SequencePlayer = {
        "Sequence": "AnimSequence'spongebobs_meth/Content/Mannequin/Animations/ThirdPersonJump_Start.ThirdPersonJump_Start'",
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
        "bLoopAnimation": false,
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
        "Name": FName("JumpStart"),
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
        "BlendSpace": "BlendSpace1D'spongebobs_meth/Content/Mannequin/Animations/ThirdPerson_IdleRun_2D.ThirdPerson_IdleRun_2D'",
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
        "Name": FName("Idle/Run"),
        "Group": FName("None")
    };
    struct FAnimNode_StateMachine AnimGraphNode_StateMachine = {
        "StateMachineIndexInClass": 0,
        "MaxTransitionsPerFrame": 3,
        "bSkipFirstUpdateTransition": true,
        "bReinitializeOnBecomingRelevant": true
    };
    bool IsInAir?;
    float Speed;

};