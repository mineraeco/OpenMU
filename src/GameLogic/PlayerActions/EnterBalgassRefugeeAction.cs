// <copyright file="EnterBalgassRefugeeAction.cs" company="MUnique">
// Licensed under the MIT License. See LICENSE file in the project root for full license information.
// </copyright>

namespace MUnique.OpenMU.GameLogic.PlayerActions;

using MUnique.OpenMU.GameLogic.PlayerActions.Quests;

/// <summary>
/// Action to enter the barracks of balgass through an npc.
/// </summary>
public class EnterBalgassRefugeeAction : EnterQuestMapAction
{
    private const byte IntoTheDarknessZoneQuestNumber = 6;
    private const byte LegacyQuestGroup = 0;
    private const short GatekeepterNpcNumber = 408;
    private const short BalgassRefugeeMapNumber = 42;

    /// <summary>
    /// Initializes a new instance of the <see cref="EnterBalgassRefugeeAction"/> class.
    /// </summary>
    public EnterBalgassRefugeeAction()
        : base(
            GatekeepterNpcNumber,
            0,
            BalgassRefugeeMapNumber,
            LegacyQuestGroup,
            IntoTheDarknessZoneQuestNumber)
    {
    }

    /// <inheritdoc />
    protected override bool CanEnter(Player player)
    {
        // MekkaMU (owner, 20 December 2026): who finished the quest of the Refuge enters again, alone too.
        if (player.GetQuestState(LegacyQuestGroup)?.LastFinishedQuest?.Number >= IntoTheDarknessZoneQuestNumber)
        {
            return true;
        }

        return base.CanEnter(player);
    }
}
