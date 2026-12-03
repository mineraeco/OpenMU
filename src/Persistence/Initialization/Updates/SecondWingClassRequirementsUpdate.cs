// <copyright file="SecondWingClassRequirementsUpdate.cs" company="MUnique">
// Licensed under the MIT License. See LICENSE file in the project root for full license information.
// </copyright>

namespace MUnique.OpenMU.Persistence.Initialization.Updates;

using System.Runtime.InteropServices;
using MUnique.OpenMU.DataModel.Configuration;
using MUnique.OpenMU.Persistence.Initialization.CharacterClasses;
using MUnique.OpenMU.Persistence.Initialization.Properties;
using MUnique.OpenMU.PlugIns;

/// <summary>
/// Removes the unevolved class from the second wings which require a class change in Season 6.
/// </summary>
[PlugIn]
[Display(Name = nameof(PlugInResources.SecondWingClasses_Name), Description = nameof(PlugInResources.SecondWingClasses_Description), ResourceType = typeof(PlugInResources))]
[Guid("997765F3-111E-4275-96A9-BAC69140A3EA")]
public class SecondWingClassRequirementsUpdate : UpdatePlugInBase
{
    /// <inheritdoc />
    public override string DataInitializationKey => VersionSeasonSix.DataInitialization.Id;

    /// <inheritdoc />
    public override string Name => PlugInResources.SecondWingClasses_Name;

    /// <inheritdoc />
    public override string Description => PlugInResources.SecondWingClasses_Description;

    /// <inheritdoc />
    public override bool IsMandatory => true;

    /// <inheritdoc />
    public override DateTime CreatedAt => new(2026, 12, 1, 0, 0, 0, DateTimeKind.Utc);

    /// <inheritdoc />
    protected override ValueTask ApplyAsync(IContext context, GameConfiguration gameConfiguration)
    {
        foreach (var wing in gameConfiguration.Items.Where(item => item.Group == 12))
        {
            CharacterClassNumber? baseClass = wing.Number switch
            {
                3 => CharacterClassNumber.FairyElf,
                4 => CharacterClassNumber.DarkWizard,
                5 => CharacterClassNumber.DarkKnight,
                42 => CharacterClassNumber.Summoner,
                _ => null,
            };

            if (baseClass is { } number && wing.QualifiedCharacters.FirstOrDefault(c => c.Number == (byte)number) is { } disqualified)
            {
                wing.QualifiedCharacters.Remove(disqualified);
            }
        }

        return ValueTask.CompletedTask;
    }
}
