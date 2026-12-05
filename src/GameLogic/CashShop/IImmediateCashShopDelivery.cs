// <copyright file="IImmediateCashShopDelivery.cs" company="MUnique">
// Licensed under the MIT License. See LICENSE file in the project root for full license information.
// </copyright>

namespace MUnique.OpenMU.GameLogic.CashShop;

using MUnique.OpenMU.GameLogic.PlugIns;

/// <summary>
/// A personal purchase applied in the same save as its payment. Previously stored products
/// can still be claimed through the ordinary delivery strategy.
/// </summary>
public interface IImmediateCashShopDelivery : ICashShopProductDeliveryPlugIn
{
    /// <summary>Reverts one successful delivery when the purchase cannot be committed.</summary>
    /// <param name="player">The buying player, still holding the persistence lock.</param>
    void RevertDelivery(Player player);
}
