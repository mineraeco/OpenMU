// <copyright file="ResetMasterSkillsChatCommandPlugIn.cs" company="MUnique">
// Licensed under the MIT License. See LICENSE file in the project root for full license information.
// </copyright>

namespace MUnique.OpenMU.GameLogic.PlugIns.ChatCommands;

using System.Runtime.InteropServices;
using MUnique.OpenMU.PlugIns;

/// <summary>
/// Returns the points invested in the current character's master skill tree.
/// </summary>
[Guid("ec78cb20-c475-40c5-a4dc-e62b02191c84")]
[PlugIn]
[Display(Name = nameof(PlugInResources.ResetMasterSkillsChatCommandPlugIn_Name), Description = nameof(PlugInResources.ResetMasterSkillsChatCommandPlugIn_Description), ResourceType = typeof(PlugInResources))]
[ChatCommandHelp(Command)]
public class ResetMasterSkillsChatCommandPlugIn : IChatCommandPlugIn
{
    private const string Command = "/resetmaster";

    /// <inheritdoc />
    public string Key => Command;

    /// <inheritdoc />
    public CharacterStatus MinCharacterStatusRequirement => CharacterStatus.Normal;

    /// <inheritdoc />
    public ValueTask HandleCommandAsync(Player player, string command) => player.ResetMasterSkillsAsync();
}
