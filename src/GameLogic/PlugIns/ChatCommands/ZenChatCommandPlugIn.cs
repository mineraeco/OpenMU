// <copyright file="ZenChatCommandPlugIn.cs" company="MUnique">
// Licensed under the MIT License. See LICENSE file in the project root for full license information.
// </copyright>

namespace MUnique.OpenMU.GameLogic.PlugIns.ChatCommands;

using System.Runtime.InteropServices;
using MUnique.OpenMU.PlugIns;

/// <summary>
/// Fills the issuing character's inventory to its configured Zen limit for testing.
/// </summary>
[Guid("3507D34E-9D53-41B9-89C0-8627125B813D")]
[PlugIn]
[Display(Name = nameof(PlugInResources.ZenChatCommandPlugIn_Name), Description = nameof(PlugInResources.ZenChatCommandPlugIn_Description), ResourceType = typeof(PlugInResources))]
[ChatCommandHelp(Command)]
public class ZenChatCommandPlugIn : IChatCommandPlugIn, IDisabledByDefault
{
    private const string Command = "/zen";

    /// <inheritdoc />
    public string Key => Command;

    /// <inheritdoc />
    public CharacterStatus MinCharacterStatusRequirement => CharacterStatus.Normal;

    /// <inheritdoc />
    public async ValueTask HandleCommandAsync(Player player, string command)
    {
        if (player.SelectedCharacter?.Inventory is null)
        {
            return;
        }

        var maximum = player.GameContext.Configuration.MaximumInventoryMoney;
        player.Money = maximum;
        await player.ShowLocalizedBlueMessageAsync(nameof(PlayerMessage.SetMoneyResult), maximum).ConfigureAwait(false);
    }
}
