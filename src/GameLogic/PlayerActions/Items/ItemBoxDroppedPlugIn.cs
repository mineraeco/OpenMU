// <copyright file="ItemBoxDroppedPlugIn.cs" company="MUnique">
// Licensed under the MIT License. See LICENSE file in the project root for full license information.
// </copyright>

namespace MUnique.OpenMU.GameLogic.PlayerActions.Items;

using System.Runtime.InteropServices;
using MUnique.OpenMU.DataModel.Configuration.Items;
using MUnique.OpenMU.GameLogic.PlugIns;
using MUnique.OpenMU.GameLogic.Views.Character;
using MUnique.OpenMU.Pathfinding;
using MUnique.OpenMU.PlugIns;
using static MUnique.OpenMU.GameLogic.PlugIns.IItemDropPlugIn;

/// <summary>
/// This plugin handles the drop of an item box, e.g. box of kundun.
/// </summary>
[PlugIn]
[Display(Name = nameof(MUnique.OpenMU.GameLogic.Properties.PlugInResources.ItemBoxDroppedPlugIn_Name), Description = nameof(MUnique.OpenMU.GameLogic.Properties.PlugInResources.ItemBoxDroppedPlugIn_Description), ResourceType = typeof(MUnique.OpenMU.GameLogic.Properties.PlugInResources))]
[Guid("3D15D55D-EEFE-4B5F-89B1-6934AB3F0BEE")]
public sealed class ItemBoxDroppedPlugIn : IItemDropPlugIn, ISupportCustomConfiguration<ItemBoxDroppedPlugIn.Settings>, ISupportDefaultCustomConfiguration
{
    /// <inheritdoc />
    public Settings? Configuration { get; set; }

    /// <inheritdoc />
    public object CreateDefaultConfig() => new Settings();

    /// <inheritdoc />
    public async ValueTask HandleItemDropAsync(Player player, Item item, Point target, ItemDropArguments dropArgs)
    {
        if (item.Definition!.DropItems.Count <= 0
            || item.Definition!.DropItems.Where(di => di.SourceItemLevel == item.Level) is not { } itemDropGroups)
        {
            return;
        }

        dropArgs.WasHandled = true;
        if (itemDropGroups.Any(g => g.RequiredCharacterLevel > player.Level))
        {
            dropArgs.Success = false;
            var requiredLevel = itemDropGroups.Max(g => g.RequiredCharacterLevel);
            await player.ShowLocalizedBlueMessageAsync(nameof(PlayerMessage.ItemBoxRequiresLevel), requiredLevel).ConfigureAwait(false);
            return;
        }

        dropArgs.Success = true;
        var (generatedItem, droppedMoneyAmount, dropEffect) = player.GameContext.DropGenerator.GenerateItemDrop(itemDropGroups);
        if (droppedMoneyAmount is not null)
        {
            var droppedMoney = new DroppedMoney(droppedMoneyAmount.Value, player.Position, player.CurrentMap!);
            await player.CurrentMap!.AddAsync(droppedMoney).ConfigureAwait(false);
        }

        if (generatedItem is not null)
        {
            if (item.Definition is { Group: 14, Number: 11 } && item.Level is >= 8 and <= 12
                && this.Configuration is { AdditionalKundunLuckChance: > 0 } settings
                && generatedItem.IsExcellent() && !generatedItem.ItemOptions.Any(o => o.ItemOption?.OptionType == ItemOptionTypes.Luck)
                && Random.Shared.NextDouble() < settings.AdditionalKundunLuckChance
                && generatedItem.Definition!.PossibleItemOptions.SelectMany(o => o.PossibleOptions).FirstOrDefault(o => o.OptionType == ItemOptionTypes.Luck) is { } luck)
            {
                generatedItem.ItemOptions.Add(new ItemOptionLink { ItemOption = luck });
            }

            var owners = player.Party?.PartyList.AsEnumerable() ?? player.GetAsEnumerable();
            var droppedItem = new DroppedItem(generatedItem, player.Position, player.CurrentMap!, player, owners);
            await player.CurrentMap!.AddAsync(droppedItem).ConfigureAwait(false);
        }

        if (dropEffect is not ItemDropEffect.Undefined)
        {
            await this.ShowDropEffectAsync(player, dropEffect).ConfigureAwait(false);
        }
    }

    /// <summary>Settings for rewards from item boxes.</summary>
    public sealed class Settings
    {
        /// <summary>Gets or sets the additional chance for eligible Excellent Kundun rewards which rolled without Luck.</summary>
        [Range(0d, 1d)]
        public double AdditionalKundunLuckChance { get; set; }
    }

    private async ValueTask ShowDropEffectAsync(Player player, ItemDropEffect dropEffect)
    {
        if (dropEffect == ItemDropEffect.Swirl)
        {
            await player.InvokeViewPlugInAsync<IShowEffectPlugIn>(p => p.ShowEffectAsync(player, IShowEffectPlugIn.EffectType.Swirl)).ConfigureAwait(false);
        }
        else
        {
            await player.InvokeViewPlugInAsync<IShowItemDropEffectPlugIn>(p => p.ShowEffectAsync(dropEffect, player.Position)).ConfigureAwait(false);
        }
    }
}