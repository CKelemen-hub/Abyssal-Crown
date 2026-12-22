using UnrealBuildTool;

public class AbyssalCrownEditorTarget : TargetRules
{
    public AbyssalCrownEditorTarget(TargetInfo Target) : base(Target)
    {
        Type = TargetType.Editor;
        DefaultBuildSettings = BuildSettingsVersion.Latest;
        ExtraModuleNames.Add("AbyssalCrown");
    }
}
