// <copyright file="InventoryExtensionDeliveryPlugIn.cs" company="MUnique">
// Licensed under the MIT License. See LICENSE file in the project root for full license information.
// </copyright>

namespace MUnique.OpenMU.GameLogic.CashShop;

using System.Runtime.InteropServices;
using MUnique.OpenMU.GameLogic.Views.CashShop;
using MUnique.OpenMU.PlugIns;

/// <summary>
/// Delivers the Magic Backpack of the cash shop by adding an inventory extension to the character.
/// </summary>
/// <remarks>
/// The server unlocks the new slots after the purchase is saved.
/// </remarks>
[PlugIn]
[Display(Name = nameof(PlugInResources.InventoryExtensionDeliveryPlugIn_Name), Description = nameof(PlugInResources.InventoryExtensionDeliveryPlugIn_Description), ResourceType = typeof(PlugInResources))]
[Guid("B53546ED-BF6D-43EE-9F51-E8663B4E663D")]
public class InventoryExtensionDeliveryPlugIn : IImmediateCashShopDelivery, ISupportCustomConfiguration<InventoryExtensionDeliveryConfiguration>, ISupportDefaultCustomConfiguration
{
    /// <summary>
    /// The item of the Magic Backpack.
    /// </summary>
    public static readonly ItemIdentifier MagicBackpack = new(162, 14);

    /// <inheritdoc />
    public ItemIdentifier Key => MagicBackpack;

    /// <inheritdoc />
    public InventoryExtensionDeliveryConfiguration? Configuration { get; set; }

    /// <summary>Gets the configured limit supported by the inventory.</summary>
    internal int MaximumExtensions => Math.Clamp(this.Configuration?.MaximumExtensions ?? InventoryConstants.MaximumNumberOfExtensions, 0, InventoryConstants.MaximumNumberOfExtensions);

    /// <inheritdoc />
    public bool CanDeliver(CashShopProduct product) => product.Duration == TimeSpan.Zero;

    /// <inheritdoc />
    public ValueTask<CashShopUseResult> DeliverAsync(Player player, CashShopProduct product)
    {
        if (player.SelectedCharacter is not { } character
            || character.InventoryExtensions >= this.MaximumExtensions)
        {
            return ValueTask.FromResult(CashShopUseResult.CannotUse);
        }

        character.InventoryExtensions++;
        return ValueTask.FromResult(CashShopUseResult.Success);
    }

    /// <inheritdoc />
    public void RevertDelivery(Player player) => player.SelectedCharacter!.InventoryExtensions--;

    /// <inheritdoc />
    public ValueTask DeliveredAsync(Player player, CashShopProduct product)
    {
        (player.Inventory as InventoryStorage)?.ActivatePurchasedExtensions();
        return player.ShowLocalizedBlueMessageAsync(nameof(PlayerMessage.CashShopInventoryExtended));
    }

    /// <inheritdoc />
    public object CreateDefaultConfig() => new InventoryExtensionDeliveryConfiguration();
}
