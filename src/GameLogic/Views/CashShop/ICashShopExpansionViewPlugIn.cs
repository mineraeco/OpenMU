// <copyright file="ICashShopExpansionViewPlugIn.cs" company="MUnique">
// Licensed under the MIT License. See LICENSE file in the project root for full license information.
// </copyright>

namespace MUnique.OpenMU.GameLogic.Views.CashShop;

/// <summary>Shows the current character and account expansion entitlements in the shop.</summary>
public interface ICashShopExpansionViewPlugIn : IViewPlugIn
{
    /// <summary>Reports absolute values after opening the shop or applying an expansion.</summary>
    /// <param name="inventoryExtensions">The expansions already applied to this character.</param>
    /// <param name="maximumExtensions">The configured maximum for this character.</param>
    /// <param name="vaultExtended">Whether the shared vault has already been expanded.</param>
    /// <param name="vaultCertificateStored">Whether the account already owns an unused certificate.</param>
    ValueTask ShowExpansionsAsync(int inventoryExtensions, int maximumExtensions, bool vaultExtended, bool vaultCertificateStored);
}
