using UnrealBuildTool;

public class AbyssalCrownTarget : TargetRules
{
    public AbyssalCrownTarget(TargetInfo Target) : base(Target)
    {
        Type = TargetType.Game;
        DefaultBuildSettings = BuildSettingsVersion.Latest;
        ExtraModuleNames.Add("AbyssalCrown");
    }
}
