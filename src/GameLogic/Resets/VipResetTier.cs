// <copyright file="VipResetTier.cs" company="MUnique">
// Licensed under the MIT License. See LICENSE file in the project root for full license information.
// </copyright>

namespace MUnique.OpenMU.GameLogic.Resets;

using MUnique.OpenMU.GameLogic.Attributes;

/// <summary>Benefits of an account's active VIP grant.</summary>
public sealed class VipResetTier
{
    /// <summary>Gets or sets the value of the account's VIP attribute.</summary>
    public int Tier { get; set; }

    /// <summary>Gets or sets the minimum character level to reset.</summary>
    public int RequiredLevel { get; set; }

    /// <summary>Gets or sets the multiplier applied to kill experience.</summary>
    public double ExperienceMultiplier { get; set; } = 1;

    /// <summary>Gets or sets the WCoin C earned per reset, or null to inherit the server setting.</summary>
    public int? CoinsPerReset { get; set; }

    /// <summary>Gets or sets the account's daily reset reward limit, or null to inherit the server setting.</summary>
    public int? DailyCoinLimit { get; set; }

    /// <summary>
    /// Gets or sets the hours a day the account's characters may level offline (<c>/offlevel</c>),
    /// or null for no limit. Zero leaves the plan without offline leveling.
    /// </summary>
    public double? OfflineLevelingHoursPerDay { get; set; }

    /// <summary>Gets or sets a value indicating whether the character can redistribute stats.</summary>
    public bool ResetStats { get; set; }

    /// <summary>Gets or sets a value indicating whether the character can refund master points.</summary>
    public bool ResetMaster { get; set; }

    /// <summary>Finds the active tier for this player; an empty policy leaves the usual reset rules in effect.</summary>
    /// <param name="player">The player whose account is being checked.</param>
    /// <returns>The configured tier, including the free tier, or null when no policy is configured.</returns>
    public static VipResetTier? For(Player player)
    {
        var config = player.GameContext.FeaturePlugIns.GetPlugIn<ResetFeaturePlugIn>()?.Configuration;
        return config?.TierFor((int)(player.Attributes?[Stats.IsVip] ?? 0));
    }
}
